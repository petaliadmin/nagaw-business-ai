import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nagaw_business_ai/core/network/dio_client.dart';

void main() {
  group('ApiException.fromDioException', () {
    test('uses the server message when the response is a Map', () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 422,
          data: {'message': 'phone invalide'},
        ),
        type: DioExceptionType.badResponse,
      );

      final api = ApiException.fromDioException(e);
      expect(api.statusCode, 422);
      expect(api.message, 'phone invalide');
    });

    test('falls back to a friendly message on connection timeouts', () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionTimeout,
      );
      final api = ApiException.fromDioException(e);
      expect(api.message, 'Délai de connexion dépassé');
    });

    test('falls back to a friendly message when offline', () {
      final e = DioException(
        requestOptions: RequestOptions(path: '/x'),
        type: DioExceptionType.connectionError,
      );
      final api = ApiException.fromDioException(e);
      expect(api.message, 'Pas de connexion internet');
    });
  });
}
