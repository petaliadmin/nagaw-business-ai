import 'package:dio/dio.dart';

enum AppExceptionKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  rateLimited,
  server,
  cancelled,
  unknown,
}

class AppException implements Exception {
  final AppExceptionKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;
  final dynamic data;

  const AppException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
    this.data,
  });

  bool get isRetriable {
    switch (kind) {
      case AppExceptionKind.network:
      case AppExceptionKind.timeout:
      case AppExceptionKind.server:
      case AppExceptionKind.rateLimited:
        return true;
      default:
        return false;
    }
  }

  factory AppException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String? serverMessage;
    if (data is Map<String, dynamic>) {
      serverMessage = data['message']?.toString() ?? data['error']?.toString();
    }

    if (e.type == DioExceptionType.cancel) {
      return AppException(
        kind: AppExceptionKind.cancelled,
        message: serverMessage ?? 'Requête annulée',
        statusCode: status,
        cause: e,
        data: data,
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return AppException(
        kind: AppExceptionKind.timeout,
        message: serverMessage ?? 'Délai de connexion dépassé',
        statusCode: status,
        cause: e,
        data: data,
      );
    }

    if (e.type == DioExceptionType.connectionError || status == null) {
      return AppException(
        kind: AppExceptionKind.network,
        message: serverMessage ?? 'Pas de connexion internet',
        statusCode: status,
        cause: e,
        data: data,
      );
    }

    if (status == 401) {
      return AppException(
        kind: AppExceptionKind.unauthorized,
        message: serverMessage ?? 'Session expirée. Reconnectez-vous.',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status == 403) {
      return AppException(
        kind: AppExceptionKind.forbidden,
        message: serverMessage ?? 'Action non autorisée',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status == 404) {
      return AppException(
        kind: AppExceptionKind.notFound,
        message: serverMessage ?? 'Ressource introuvable',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status == 409) {
      return AppException(
        kind: AppExceptionKind.conflict,
        message: serverMessage ?? 'Conflit avec une ressource existante',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status == 422 || status == 400) {
      return AppException(
        kind: AppExceptionKind.validation,
        message: serverMessage ?? 'Données invalides',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status == 429) {
      return AppException(
        kind: AppExceptionKind.rateLimited,
        message: serverMessage ?? 'Trop de requêtes, réessayez plus tard',
        statusCode: status,
        cause: e,
        data: data,
      );
    }
    if (status >= 500) {
      return AppException(
        kind: AppExceptionKind.server,
        message: serverMessage ?? 'Erreur serveur, réessayez',
        statusCode: status,
        cause: e,
        data: data,
      );
    }

    return AppException(
      kind: AppExceptionKind.unknown,
      message: serverMessage ?? 'Une erreur est survenue',
      statusCode: status,
      cause: e,
      data: data,
    );
  }

  @override
  String toString() => 'AppException(${kind.name}, $statusCode): $message';
}
