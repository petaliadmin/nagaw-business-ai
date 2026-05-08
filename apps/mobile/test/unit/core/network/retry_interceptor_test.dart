import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nagaw_business_ai/core/network/retry_interceptor.dart';

import '../../../helpers/mock_dio.dart';

class _MockHandler extends Mock implements ErrorInterceptorHandler {}

void main() {
  setUpAll(registerDioFallbacks);

  late MockDio dio;
  late RetryInterceptor interceptor;

  setUp(() {
    dio = MockDio();
    interceptor = RetryInterceptor(
      dio: dio,
      maxAttempts: 3,
      initialDelay: const Duration(milliseconds: 1),
    );
  });

  test('does not retry on 4xx (except 429)', () async {
    final handler = _MockHandler();
    final err = DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 400,
      ),
      type: DioExceptionType.badResponse,
    );

    await interceptor.onError(err, handler);

    verify(() => handler.next(err)).called(1);
    verifyNever(() => dio.fetch<dynamic>(any()));
  });

  test('retries on connection error and resolves on success', () async {
    final handler = _MockHandler();
    final err = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );

    final ok = Response<dynamic>(
      requestOptions: err.requestOptions,
      statusCode: 200,
      data: {'ok': true},
    );
    when(() => dio.fetch<dynamic>(any())).thenAnswer((_) async => ok);

    await interceptor.onError(err, handler);

    verify(() => dio.fetch<dynamic>(any())).called(1);
    verify(() => handler.resolve(ok)).called(1);
  });

  test('retries on 429 and on 5xx', () async {
    for (final status in [429, 500, 503]) {
      final handler = _MockHandler();
      final err = DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: status,
        ),
        type: DioExceptionType.badResponse,
      );
      when(() => dio.fetch<dynamic>(any())).thenAnswer(
        (_) async => Response<dynamic>(
          requestOptions: err.requestOptions,
          statusCode: 200,
        ),
      );

      await interceptor.onError(err, handler);

      verify(() => dio.fetch<dynamic>(any())).called(1);
      verify(() => handler.resolve(any())).called(1);
    }
  });
}
