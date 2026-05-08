import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nagaw_business_ai/core/constants/api_endpoints.dart';
import 'package:nagaw_business_ai/features/auth/data/auth_repository.dart';

import '../../../helpers/fake_secure_storage.dart';
import '../../../helpers/mock_dio.dart';

void main() {
  setUpAll(registerDioFallbacks);

  late MockDio dio;
  late AuthRepository repo;
  late FakeSecureStorage secureStorage;

  setUp(() {
    secureStorage = FakeSecureStorage()..install();
    dio = MockDio();
    repo = AuthRepository(dio: dio);
  });

  tearDown(() => secureStorage.uninstall());

  Response<dynamic> jsonResponse(Map<String, dynamic> data, [int status = 200]) =>
      Response<dynamic>(
        requestOptions: RequestOptions(path: ''),
        statusCode: status,
        data: data,
      );

  Future<void> seedTokens() async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'nagaw_access_token', value: 'access');
    await storage.write(key: 'nagaw_refresh_token', value: 'refresh');
  }

  group('sendOtp', () {
    test('posts the phone number to the OTP endpoint', () async {
      when(() => dio.post(any(), data: any(named: 'data')))
          .thenAnswer((_) async => jsonResponse({'success': true}));

      await repo.sendOtp('+221770000000');

      verify(() => dio.post(
            ApiEndpoints.authSendOtp,
            data: {'phone': '+221770000000'},
          )).called(1);
    });
  });

  group('getMe', () {
    test('returns null when no tokens are stored', () async {
      final user = await repo.getMe();
      expect(user, isNull);
      verifyNever(() => dio.get(any()));
    });

    test('returns null on 401 (caller-handled invalid session)', () async {
      await seedTokens();
      when(() => dio.get(any())).thenThrow(unauthorizedException(ApiEndpoints.authMe));

      final user = await repo.getMe();
      expect(user, isNull);
    });

    test('rethrows non-401 DioException so callers can surface the error',
        () async {
      await seedTokens();
      when(() => dio.get(any()))
          .thenThrow(networkException(ApiEndpoints.authMe));

      expect(repo.getMe(), throwsA(isA<DioException>()));
    });

    test('parses the user payload on success', () async {
      await seedTokens();
      when(() => dio.get(any())).thenAnswer((_) async => jsonResponse({
            'id': 'u_1',
            'phone': '+221770000000',
            'name': 'Aminata',
            'role': 'merchant',
          }));

      final user = await repo.getMe();
      expect(user, isNotNull);
      expect(user!.id, 'u_1');
      expect(user.phone, '+221770000000');
      expect(user.role, 'merchant');
    });
  });
}
