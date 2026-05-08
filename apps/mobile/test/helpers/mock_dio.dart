import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

class FakeRequestOptions extends Fake implements RequestOptions {}

class FakeOptions extends Fake implements Options {}

class FakeResponse extends Fake implements Response<dynamic> {}

void registerDioFallbacks() {
  registerFallbackValue(FakeRequestOptions());
  registerFallbackValue(FakeOptions());
  registerFallbackValue(FakeResponse());
}

DioException notFoundException(String path) => DioException(
      requestOptions: RequestOptions(path: path),
      response: Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 404,
        data: {'message': 'not found'},
      ),
      type: DioExceptionType.badResponse,
    );

DioException unauthorizedException(String path) => DioException(
      requestOptions: RequestOptions(path: path),
      response: Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 401,
        data: {'message': 'unauthorized'},
      ),
      type: DioExceptionType.badResponse,
    );

DioException networkException(String path) => DioException(
      requestOptions: RequestOptions(path: path),
      type: DioExceptionType.connectionError,
      error: 'no internet',
    );
