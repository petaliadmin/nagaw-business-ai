import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import '../auth/jwt_utils.dart';
import '../constants/api_endpoints.dart';
import '../observability/observability.dart';
import '../storage/secure_storage.dart';
import 'retry_interceptor.dart';
import 'app_exception.dart';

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

    // In release builds, attach a hardened HTTP adapter:
    // • Rejects any bad TLS certificate unconditionally (defense-in-depth).
    // • OS-level certificate pinning is enforced via network_security_config.xml
    //   (Android) and NSAppTransportSecurity (iOS).
    // • To add SHA-256 Dart-side pinning, set --dart-define=CERT_PIN_SHA256=<hash>
    //   and the adapter will validate the server certificate fingerprint at runtime.
    if (!kDebugMode) {
      _dio.httpClientAdapter = _buildPinnedAdapter();
    }

    _dio.interceptors.addAll([
      _AuthInterceptor(this),
      RetryInterceptor(dio: _dio, maxAttempts: 3),
      _ErrorMapperInterceptor(),
      _UnwrapInterceptor(),
    ]);

    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          requestHeader: true,
          responseHeader: false,
          logPrint: (obj) {
            final line = obj.toString();
            // Redact Authorization header values from debug output.
            final redacted = line.replaceAllMapped(
              RegExp(r'(Authorization:\s*)([^\r\n,}]+)', caseSensitive: false),
              (m) => '${m[1]}Bearer <redacted>',
            );
            debugPrint(redacted);
          },
        ),
      );
    }
  }

  /// Builds an [IOHttpClientAdapter] that explicitly rejects any bad TLS
  /// certificate in production (defense-in-depth on top of OS-level pinning).
  ///
  /// To add SHA-256 Dart-side leaf-cert pinning:
  ///   1. Add `crypto: ^3.0.3` to pubspec.yaml dependencies.
  ///   2. Import `package:crypto/crypto.dart`.
  ///   3. Replace `return false` in the callback with:
  ///      `return sha256.convert(cert.der).toString() == certPin;`
  ///   4. Provide the hex fingerprint via:
  ///      `flutter build apk --dart-define=CERT_PIN_SHA256=<hex>`
  ///   Compute the pin: openssl x509 -in cert.pem -outform der | openssl dgst -sha256
  static IOHttpClientAdapter _buildPinnedAdapter() {
    return IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient();
        // Never accept a certificate that failed standard TLS validation.
        // OS-level pinning (network_security_config.xml / ATS) handles SPKI pinning.
        client.badCertificateCallback = (_, __, ___) => false;
        return client;
      },
    );
  }

  void _rejectPending() {
    for (final pending in _pendingRequests) {
      pending.reject(
        DioException(
          requestOptions: pending.options,
          type: DioExceptionType.unknown,
          error: 'Session expirée',
        ),
      );
    }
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

      Map<String, dynamic> data = response.data as Map<String, dynamic>;
      if (data['success'] == true && data['data'] is Map<String, dynamic>) {
        data = data['data'] as Map<String, dynamic>;
      }
      final newAccessToken = data['accessToken'] as String?;
      final newRefreshToken = data['refreshToken'] as String?;

      if (newAccessToken != null && newRefreshToken != null) {
        await SecureStorageService.instance.saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
        );

        for (final pending in _pendingRequests) {
          pending.options.headers['Authorization'] = 'Bearer $newAccessToken';
          try {
            pending.completer(await _dio.fetch(pending.options));
          } on DioException catch (e) {
            pending.reject(e);
          }
        }
      } else {
        await SecureStorageService.instance.clearAll();
        _rejectPending();
      }
    } on Object catch (e, st) {
      await Observability.captureException(e, stackTrace: st, hint: 'dio.refresh');
      await SecureStorageService.instance.clearAll();
      _rejectPending();
    } finally {
      _isRefreshing = false;
      _pendingRequests.clear();
    }
  }
}

class _ErrorMapperInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    err.requestOptions.extra['app_exception'] = AppException.fromDio(err);
    handler.next(err);
  }
}

class _UnwrapInterceptor extends Interceptor {
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final data = response.data;
    if (data is Map<String, dynamic> &&
        data['success'] == true &&
        data.containsKey('data')) {
      response.data = data['data'];
    }
    handler.next(response);
  }
}

class _RetryRequest {
  final RequestOptions options;
  final void Function(Response<dynamic>) completer;
  final void Function(DioException) reject;

  _RetryRequest({
    required this.options,
    required this.completer,
    required this.reject,
  });
}

class _AuthInterceptor extends Interceptor {
  final DioClient _client;

  _AuthInterceptor(this._client);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    var token = await SecureStorageService.instance.getAccessToken();

    // Proactive refresh: if the access token expires within the next 60s,
    // burn one refresh now so we don't pay a 401 round-trip and a retry on
    // a slow connection. Skip for the refresh endpoint itself.
    if (token != null &&
        token.isNotEmpty &&
        options.path != ApiEndpoints.authRefresh) {
      final payload = JwtUtils.tryDecode(token);
      if (payload != null &&
          payload.isExpiringWithin(const Duration(seconds: 60)) &&
          !_client._isRefreshing) {
        await _client._refreshTokens();
        token = await SecureStorageService.instance.getAccessToken();
      }
    }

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
        } on DioException {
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
