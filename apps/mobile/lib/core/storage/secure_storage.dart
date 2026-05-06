import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage service for JWT tokens and sensitive data
class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // ── Keys ───────────────────────────────────────────────────────────────────
  static const String _accessTokenKey = 'nagaw_access_token';
  static const String _refreshTokenKey = 'nagaw_refresh_token';
  static const String _userIdKey = 'nagaw_user_id';
  static const String _phoneKey = 'nagaw_phone';
  static const String _merchantNameKey = 'nagaw_merchant_name';

  // ── Access Token ───────────────────────────────────────────────────────────
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: _accessTokenKey, value: token);
  }

  Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  Future<void> deleteAccessToken() async {
    await _storage.delete(key: _accessTokenKey);
  }

  // ── Refresh Token ──────────────────────────────────────────────────────────
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  // ── User Info ──────────────────────────────────────────────────────────────
  Future<void> saveUserId(String id) async {
    await _storage.write(key: _userIdKey, value: id);
  }

  Future<String?> getUserId() async {
    return await _storage.read(key: _userIdKey);
  }

  Future<void> savePhone(String phone) async {
    await _storage.write(key: _phoneKey, value: phone);
  }

  Future<String?> getPhone() async {
    return await _storage.read(key: _phoneKey);
  }

  Future<void> saveMerchantName(String name) async {
    await _storage.write(key: _merchantNameKey, value: name);
  }

  Future<String?> getMerchantName() async {
    return await _storage.read(key: _merchantNameKey);
  }

  // ── Tokens Helper ──────────────────────────────────────────────────────────
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      saveAccessToken(accessToken),
      saveRefreshToken(refreshToken),
    ]);
  }

  Future<bool> hasValidTokens() async {
    final accessToken = await getAccessToken();
    final refreshToken = await getRefreshToken();
    return accessToken != null && accessToken.isNotEmpty &&
        refreshToken != null && refreshToken.isNotEmpty;
  }

  // ── Clear All ──────────────────────────────────────────────────────────────
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
