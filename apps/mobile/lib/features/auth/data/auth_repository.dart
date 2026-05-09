import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/observability/observability.dart';
import '../../../core/storage/secure_storage.dart';
import '../domain/models/user_model.dart';

class AuthRepository {
  AuthRepository({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;

  final Dio _dio;

  Future<void> sendOtp(String phone) async {
    await _dio.post(ApiEndpoints.authSendOtp, data: {'phone': phone});
  }

  Future<UserModel> verifyOtp(String phone, String otp) async {
    final response = await _dio.post(
      ApiEndpoints.authVerifyOtp,
      data: {'phone': phone, 'otp': otp},
    );
    final data = response.data as Map<String, dynamic>;
    final accessToken = data['accessToken'] as String;
    final refreshToken = data['refreshToken'] as String;
    final userData = data['user'] as Map<String, dynamic>;

    await SecureStorageService.instance.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    final user = UserModel.fromJson(userData);
    await SecureStorageService.instance.saveUserId(user.id);
    await SecureStorageService.instance.savePhone(user.phone);
    if (user.businessName != null) {
      await SecureStorageService.instance.saveMerchantName(user.businessName!);
    }

    return user;
  }

  /// Returns the current user, or `null` when there is no valid session
  /// (no tokens or backend says 401). Other errors are reported to Sentry
  /// and rethrown so callers can surface them.
  Future<UserModel?> getMe() async {
    final hasTokens = await SecureStorageService.instance.hasValidTokens();
    if (!hasTokens) return null;

    try {
      final response = await _dio.get(ApiEndpoints.authMe);
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e, st) {
      if (e.response?.statusCode == 401) return null;
      await Observability.captureException(e, stackTrace: st, hint: 'auth.getMe');
      rethrow;
    }
  }

  Future<void> logout() async {
    final refreshToken = await SecureStorageService.instance.getRefreshToken();
    try {
      // Backend revokes the refresh token server-side; send it in the body.
      await _dio.post(
        ApiEndpoints.authLogout,
        data: {'refreshToken': refreshToken ?? ''},
      );
    } on DioException catch (e, st) {
      // Best-effort: even if the server can't be reached we still wipe local
      // state below. Just record it for visibility.
      await Observability.captureException(e, stackTrace: st, hint: 'auth.logout');
    }
    await SecureStorageService.instance.clearAll();
  }
}
