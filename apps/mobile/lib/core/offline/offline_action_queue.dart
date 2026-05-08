import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../network/dio_client.dart';
import '../observability/observability.dart';
import 'offline_cache.dart';

enum OfflineActionStatus { queued, sending, failed }

class OfflineAction {
  final String id;
  final String method; // POST, PATCH, DELETE
  final String path;
  final Map<String, dynamic>? body;
  final DateTime createdAt;
  final int attempts;
  final OfflineActionStatus status;
  final DateTime? nextAttemptAt;
  final String? lastError;

  const OfflineAction({
    required this.id,
    required this.method,
    required this.path,
    this.body,
    required this.createdAt,
    this.attempts = 0,
    this.status = OfflineActionStatus.queued,
    this.nextAttemptAt,
    this.lastError,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'method': method,
        'path': path,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'attempts': attempts,
        'status': status.name,
        if (nextAttemptAt != null)
          'nextAttemptAt': nextAttemptAt!.toIso8601String(),
        if (lastError != null) 'lastError': lastError,
      };

  factory OfflineAction.fromMap(Map<dynamic, dynamic> map) {
    DateTime? parseDate(Object? v) =>
        v is String ? DateTime.tryParse(v) : null;
    return OfflineAction(
      id: map['id'] as String,
      method: map['method'] as String,
      path: map['path'] as String,
      body: (map['body'] as Map?)?.cast<String, dynamic>(),
      createdAt: DateTime.parse(map['createdAt'] as String),
      attempts: (map['attempts'] as int?) ?? 0,
      status: OfflineActionStatus.values.firstWhere(
        (s) => s.name == (map['status'] as String? ?? 'queued'),
        orElse: () => OfflineActionStatus.queued,
      ),
      nextAttemptAt: parseDate(map['nextAttemptAt']),
      lastError: map['lastError'] as String?,
    );
  }

  OfflineAction copyWith({
    int? attempts,
    OfflineActionStatus? status,
    DateTime? nextAttemptAt,
    String? lastError,
    bool clearNextAttempt = false,
    bool clearLastError = false,
  }) {
    return OfflineAction(
      id: id,
      method: method,
      path: path,
      body: body,
      createdAt: createdAt,
      attempts: attempts ?? this.attempts,
      status: status ?? this.status,
      nextAttemptAt: clearNextAttempt ? null : (nextAttemptAt ?? this.nextAttemptAt),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}

class OfflineActionQueue {
  OfflineActionQueue._();
  static final OfflineActionQueue instance = OfflineActionQueue._();

  /// Maximum retry attempts before an action is moved to the DLQ.
  static const int maxAttempts = 5;

  /// Cap for the exponential backoff delay.
  static const Duration maxBackoff = Duration(minutes: 5);

  final _uuid = const Uuid();
  final _random = Random();
  final _changes = StreamController<void>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _replaying = false;

  Box<dynamic> get _box => Hive.box<dynamic>(OfflineCache.boxQueue);
  Box<dynamic> get _dlq => Hive.box<dynamic>(OfflineCache.boxDlq);

  /// Emits whenever the queue or DLQ contents change. Used by the
  /// "Actions en attente" screen to refresh.
  Stream<void> get changes => _changes.stream;

  Future<void> start() async {
    _sub ??= Connectivity().onConnectivityChanged.listen((results) async {
      if (results.any((r) => r != ConnectivityResult.none)) {
        await replay();
      }
    });
    await replay();
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
  }

  /// Enqueue a mutation for later replay. Returns the persisted action with
  /// a fresh idempotency key the server can use to deduplicate retries.
  Future<OfflineAction> enqueue({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final action = OfflineAction(
      id: _uuid.v4(),
      method: method,
      path: path,
      body: body,
      createdAt: DateTime.now(),
    );
    await _box.put(action.id, action.toMap());
    _changes.add(null);
    return action;
  }

  /// Pending = queued or failed (and waiting for the next backoff window).
  List<OfflineAction> pending() {
    return _box.values
        .whereType<Map>()
        .map(OfflineAction.fromMap)
        .where((a) => a.status != OfflineActionStatus.sending)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  List<OfflineAction> deadLettered() {
    return _dlq.values
        .whereType<Map>()
        .map(OfflineAction.fromMap)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> deleteFromDlq(String id) async {
    await _dlq.delete(id);
    _changes.add(null);
  }

  /// Move a DLQ entry back to the active queue with attempts reset, so the
  /// user can manually re-trigger after fixing whatever broke.
  Future<void> retryFromDlq(String id) async {
    final raw = _dlq.get(id);
    if (raw is! Map) return;
    final action = OfflineAction.fromMap(raw).copyWith(
      attempts: 0,
      status: OfflineActionStatus.queued,
      clearNextAttempt: true,
      clearLastError: true,
    );
    await _box.put(action.id, action.toMap());
    await _dlq.delete(id);
    _changes.add(null);
    unawaited(replay());
  }

  Future<void> replay() async {
    if (_replaying) return;
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.every((r) => r == ConnectivityResult.none)) return;

    _replaying = true;
    try {
      final now = DateTime.now();
      for (final action in pending()) {
        // Honour the backoff window — don't hammer the server.
        final next = action.nextAttemptAt;
        if (next != null && next.isAfter(now)) continue;
        await _send(action);
      }
    } finally {
      _replaying = false;
    }
  }

  Duration _backoff(int attempts) {
    final base = Duration(seconds: 1 << min(attempts, 8));
    final capped = base > maxBackoff ? maxBackoff : base;
    // Add up to 25% jitter so reconnect storms don't thunder the API.
    final jitterMs = _random.nextInt(capped.inMilliseconds ~/ 4 + 1);
    return capped + Duration(milliseconds: jitterMs);
  }

  Future<void> _send(OfflineAction action) async {
    final dio = DioClient.instance.dio;
    await _box.put(
      action.id,
      action.copyWith(status: OfflineActionStatus.sending).toMap(),
    );
    _changes.add(null);

    try {
      await dio.request<dynamic>(
        action.path,
        data: action.body,
        options: Options(
          method: action.method,
          headers: {
            // Backend dedupes retries via this header.
            'Idempotency-Key': action.id,
          },
        ),
      );
      await _box.delete(action.id);
      _changes.add(null);
    } on DioException catch (e, st) {
      final attempts = action.attempts + 1;
      final nextAttempt = DateTime.now().add(_backoff(attempts));
      final next = action.copyWith(
        attempts: attempts,
        status: OfflineActionStatus.failed,
        nextAttemptAt: nextAttempt,
        lastError: _formatError(e),
      );

      if (attempts >= maxAttempts) {
        await Observability.captureException(
          e,
          stackTrace: st,
          hint: 'offline_queue.terminal_failure ${action.method} ${action.path}',
        );
        try {
          await _dlq.put(action.id, next.toMap());
        } on Object {
          // DLQ unavailable — fall back to deletion.
        }
        await _box.delete(action.id);
      } else {
        await _box.put(action.id, next.toMap());
      }
      _changes.add(null);
    }
  }

  String _formatError(DioException e) {
    final code = e.response?.statusCode;
    if (code != null) return 'HTTP $code';
    return e.type.name;
  }
}

final offlineQueueProvider = Provider<OfflineActionQueue>(
  (ref) => OfflineActionQueue.instance,
);

final connectivityProvider = StreamProvider<bool>((ref) {
  return Connectivity().onConnectivityChanged.map(
        (results) => results.any((r) => r != ConnectivityResult.none),
      );
});
