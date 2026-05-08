import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'hive_encryption.dart';

class OfflineCache {
  OfflineCache._();
  static final OfflineCache instance = OfflineCache._();

  // Encrypted box names (v1). Old plaintext boxes use the legacy names below.
  static const String boxConversations = 'cache_conversations_v1';
  static const String boxCustomers = 'cache_customers_v1';
  static const String boxProducts = 'cache_products_v1';
  static const String boxInvoices = 'cache_invoices_v1';
  static const String boxQueue = 'offline_action_queue_v1';
  static const String boxDlq = 'offline_action_dlq_v1';

  // Names used before encryption was enabled. Migration moves data from
  // these into the v1 boxes and then deletes the legacy box from disk.
  static const _legacyNames = <String, String>{
    'cache_conversations': boxConversations,
    'cache_customers': boxCustomers,
    'cache_products': boxProducts,
    'cache_invoices': boxInvoices,
    'offline_action_queue': boxQueue,
  };

  static const _migrationDoneKey = 'hive_migration_v1_done';
  static const _migrationStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();

    final key = await HiveEncryption.instance.getOrCreateKey();
    final cipher = HiveAesCipher(key);

    await _migrateLegacyIfNeeded(cipher);

    await Future.wait([
      Hive.openBox<dynamic>(boxConversations, encryptionCipher: cipher),
      Hive.openBox<dynamic>(boxCustomers, encryptionCipher: cipher),
      Hive.openBox<dynamic>(boxProducts, encryptionCipher: cipher),
      Hive.openBox<dynamic>(boxInvoices, encryptionCipher: cipher),
      Hive.openBox<dynamic>(boxQueue, encryptionCipher: cipher),
      Hive.openBox<dynamic>(boxDlq, encryptionCipher: cipher),
    ]);
    _initialized = true;
  }

  Future<void> _migrateLegacyIfNeeded(HiveAesCipher cipher) async {
    final done = await _migrationStorage.read(key: _migrationDoneKey);
    if (done == 'true') return;

    for (final entry in _legacyNames.entries) {
      final legacyName = entry.key;
      final newName = entry.value;
      if (!await Hive.boxExists(legacyName)) continue;

      try {
        final legacy = await Hive.openBox<dynamic>(legacyName);
        final target = await Hive.openBox<dynamic>(
          newName,
          encryptionCipher: cipher,
        );
        for (final k in legacy.keys) {
          target.put(k, legacy.get(k));
        }
        await legacy.close();
        await Hive.deleteBoxFromDisk(legacyName);
        await target.close();
      } on Object {
        // If a legacy box can't be opened (corrupt), drop it rather than
        // blocking startup forever.
        await Hive.deleteBoxFromDisk(legacyName);
      }
    }

    await _migrationStorage.write(key: _migrationDoneKey, value: 'true');
  }

  Box<dynamic> _box(String name) => Hive.box<dynamic>(name);

  /// Default cache TTL — entries older than this are treated as missing.
  static const Duration defaultTtl = Duration(hours: 6);

  Future<void> putList(
    String boxName,
    String key,
    List<dynamic> value, {
    int? capLast,
    Duration? ttl,
  }) async {
    final list = capLast != null && value.length > capLast
        ? value.sublist(value.length - capLast)
        : value;
    final effectiveTtl = ttl ?? defaultTtl;
    final wrapped = <String, dynamic>{
      'value': list,
      'expiresAt': DateTime.now()
          .add(effectiveTtl)
          .toIso8601String(),
    };
    await _box(boxName).put(key, wrapped);
  }

  List<dynamic>? getList(String boxName, String key) {
    final raw = _box(boxName).get(key);
    // Back-compat: old entries are bare lists; treat them as fresh once,
    // they'll be replaced on next write.
    if (raw is List) return raw;
    if (raw is Map) {
      final expiresAtRaw = raw['expiresAt'];
      if (expiresAtRaw is String) {
        final expiresAt = DateTime.tryParse(expiresAtRaw);
        if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
          // Expired — purge lazily so the next read goes back to the network.
          unawaited(_box(boxName).delete(key));
          return null;
        }
      }
      final value = raw['value'];
      if (value is List) return value;
    }
    return null;
  }

  /// Walk every cache box and drop expired entries. Cheap to call on app
  /// startup since the boxes are small.
  Future<void> purgeExpired() async {
    final now = DateTime.now();
    for (final name in const [
      boxConversations,
      boxCustomers,
      boxProducts,
      boxInvoices,
    ]) {
      final box = _box(name);
      final toDelete = <dynamic>[];
      for (final key in box.keys) {
        final raw = box.get(key);
        if (raw is Map) {
          final expRaw = raw['expiresAt'];
          if (expRaw is String) {
            final exp = DateTime.tryParse(expRaw);
            if (exp != null && now.isAfter(exp)) toDelete.add(key);
          }
        }
      }
      for (final k in toDelete) {
        await box.delete(k);
      }
    }
  }

  Future<void> clearAll() async {
    await Future.wait([
      _box(boxConversations).clear(),
      _box(boxCustomers).clear(),
      _box(boxProducts).clear(),
      _box(boxInvoices).clear(),
      _box(boxQueue).clear(),
      _box(boxDlq).clear(),
    ]);
  }
}
