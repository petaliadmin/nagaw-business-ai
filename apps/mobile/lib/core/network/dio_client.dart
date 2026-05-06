import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage.dart';

/// Dio HTTP client with JWT interceptor, 401 auto-refresh, and retry logic
class DioClient {
  DioClient._();
  static final DioClient instance = DioClient._();

  late final Dio _dio;
  bool _isRefreshing = false;
  final List<_RetryRequest> _pendingRequests = [];

  Dio get dio => _dio;

  void initialize() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(milliseconds: ApiEndpoints.connectTimeout),
        receiveTimeout: const Duration(milliseconds: ApiEndpoints.receiveTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([
      _AuthInterceptor(this),
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (obj) => debugPrint(obj.toString()),
      ),
    ]);
  }

  Future<void> _refreshTokens() async {
    _isRefreshing = true;
    try {
      final refreshToken = await SecureStorageService.instance.getRefreshToken();
      if (refreshToken == null) {
        await SecureStorageService.instance.clearAll();
        _isRefreshing = false;
        _pendingRequests.clear();
        return;
      }

      final response = await Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl)).post(
        ApiEndpoints.authRefresh,
        data: {'refreshToken': refreshToken},
      );

      final data = response.data as Map<String, dynamic>;
      final newAccessToken = data['accessToken'] as String?;
      final newRefreshToken = data['refreshToken'] as String?;

      if (newAccessToken != null && newRefreshToken != null) {
        await SecureStorageService.instance.saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
        );

        // Retry all pending requests
        for (final pending in _pendingRequests) {
          pending.options.headers['Authorization'] = 'Bearer $newAccessToken';
          pending.completer(await _dio.fetch(pending.options));
        }
      } else {
        await SecureStorageService.instance.clearAll();
      }
    } catch (e) {
      await SecureStorageService.instance.clearAll();
    } finally {
      _isRefreshing = false;
      _pendingRequests.clear();
    }
  }

  static void debugPrint(String message) {
    assert(() {
      // ignore: avoid_print
      print('[DioClient] $message');
      return true;
    }());
  }
}

class _RetryRequest {
  final RequestOptions options;
  final void Function(Response<dynamic>) completer;

  _RetryRequest({required this.options, required this.completer});
}

class _AuthInterceptor extends Interceptor {
  final DioClient _client;

  _AuthInterceptor(this._client);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await SecureStorageService.instance.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final requestOptions = err.requestOptions;

      // Don't retry refresh endpoint to avoid infinite loop
      if (requestOptions.path == ApiEndpoints.authRefresh) {
        await SecureStorageService.instance.clearAll();
        handler.next(err);
        return;
      }

      if (!_client._isRefreshing) {
        await _client._refreshTokens();
        try {
          final token = await SecureStorageService.instance.getAccessToken();
          if (token != null) {
            requestOptions.headers['Authorization'] = 'Bearer $token';
            final response = await _client.dio.fetch(requestOptions);
            handler.resolve(response);
            return;
          }
        } catch (e) {
          handler.next(err);
          return;
        }
      }
    }
    handler.next(err);
  }
}

/// App-level exception wrapper for API errors
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.data,
  });

  factory ApiException.fromDioException(DioException e) {
    final statusCode = e.response?.statusCode;
    final responseData = e.response?.data;

    String message;
    if (responseData is Map<String, dynamic>) {
      message = responseData['message']?.toString() ??
          responseData['error']?.toString() ??
          'Une erreur est survenue';
    } else {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          message = 'Délai de connexion dépassé';
        case DioExceptionType.connectionError:
          message = 'Pas de connexion internet';
        default:
          message = 'Une erreur est survenue';
      }
    }

    return ApiException(
      message: message,
      statusCode: statusCode,
      data: responseData,
    );
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
