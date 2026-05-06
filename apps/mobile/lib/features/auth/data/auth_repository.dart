import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/storage/secure_storage.dart';
import '../domain/models/user_model.dart';

class AuthRepository {
  final _dio = DioClient.instance.dio;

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

  Future<UserModel?> getMe() async {
    try {
      final hasTokens = await SecureStorageService.instance.hasValidTokens();
      if (!hasTokens) return null;

      final response = await _dio.get(ApiEndpoints.authMe);
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiEndpoints.authLogout);
    } catch (_) {}
    await SecureStorageService.instance.clearAll();
  }
}
