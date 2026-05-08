import 'package:flutter_test/flutter_test.dart';
import 'package:nagaw_business_ai/core/offline/offline_action_queue.dart';

void main() {
  group('OfflineAction', () {
    test('round-trips through toMap / fromMap', () {
      final original = OfflineAction(
        id: 'abc',
        method: 'POST',
        path: '/invoices',
        body: const {'amount': 1000},
        createdAt: DateTime.utc(2026, 5, 9, 12),
        attempts: 2,
        status: OfflineActionStatus.failed,
        nextAttemptAt: DateTime.utc(2026, 5, 9, 12, 30),
        lastError: 'HTTP 502',
      );

      final restored = OfflineAction.fromMap(original.toMap());

      expect(restored.id, original.id);
      expect(restored.method, original.method);
      expect(restored.path, original.path);
      expect(restored.body, original.body);
      expect(restored.createdAt.toUtc(), original.createdAt);
      expect(restored.attempts, original.attempts);
      expect(restored.status, original.status);
      expect(restored.nextAttemptAt!.toUtc(), original.nextAttemptAt);
      expect(restored.lastError, 'HTTP 502');
    });

    test('copyWith() can clear backoff fields', () {
      final retried = OfflineAction(
        id: 'a',
        method: 'POST',
        path: '/x',
        createdAt: DateTime.utc(2026, 5, 9),
        nextAttemptAt: DateTime.utc(2026, 5, 9, 1),
        lastError: 'HTTP 500',
      ).copyWith(clearNextAttempt: true, clearLastError: true);
      expect(retried.nextAttemptAt, isNull);
      expect(retried.lastError, isNull);
    });

    test('copyWith() bumps attempts and status independently', () {
      final base = OfflineAction(
        id: 'a',
        method: 'POST',
        path: '/x',
        createdAt: DateTime.utc(2026, 5, 9),
      );
      final retried = base.copyWith(attempts: 1, status: OfflineActionStatus.failed);
      expect(retried.id, 'a');
      expect(retried.attempts, 1);
      expect(retried.status, OfflineActionStatus.failed);
      // Original is untouched.
      expect(base.attempts, 0);
      expect(base.status, OfflineActionStatus.queued);
    });

    test('fromMap defaults to queued when status is missing/unknown', () {
      final created = DateTime.utc(2026, 5, 9).toIso8601String();
      final a = OfflineAction.fromMap({
        'id': 'a',
        'method': 'POST',
        'path': '/x',
        'createdAt': created,
      });
      expect(a.status, OfflineActionStatus.queued);

      final b = OfflineAction.fromMap({
        'id': 'b',
        'method': 'POST',
        'path': '/x',
        'createdAt': created,
        'status': 'totally-not-a-status',
      });
      expect(b.status, OfflineActionStatus.queued);
    });
  });
}
