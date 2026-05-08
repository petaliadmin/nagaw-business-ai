import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

/// Manages the symmetric key used to encrypt every Hive box.
///
/// The key is generated once on first launch with [Hive.generateSecureKey]
/// and persisted into [FlutterSecureStorage] (Keychain on iOS, encrypted
/// SharedPreferences on Android). A device-only `accessibility` policy is
/// used so the key is unavailable while the device is locked at boot.
class HiveEncryption {
  HiveEncryption._();
  static final HiveEncryption instance = HiveEncryption._();

  static const _hiveKeyId = 'hive_encryption_key_v1';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  List<int>? _cached;

  Future<List<int>> getOrCreateKey() async {
    if (_cached != null) return _cached!;
    final existing = await _storage.read(key: _hiveKeyId);
    if (existing != null && existing.isNotEmpty) {
      try {
        _cached = base64Url.decode(existing);
        return _cached!;
      } on FormatException {
        // Key corrupted on disk — regenerate (data already encrypted with
        // unrecoverable key would be lost; we treat this as a wipe).
        await _storage.delete(key: _hiveKeyId);
      }
    }
    final key = Hive.generateSecureKey();
    await _storage.write(key: _hiveKeyId, value: base64UrlEncode(key));
    _cached = key;
    return key;
  }

  HiveAesCipher cipher(List<int> key) => HiveAesCipher(key);
}
