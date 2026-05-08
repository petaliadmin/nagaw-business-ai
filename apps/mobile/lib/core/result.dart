/// Lightweight `Result<T, AppError>` for repositories that prefer to surface
/// errors as data rather than throwing. Use this instead of swallowing
/// exceptions in `catch (_) {}` blocks.
sealed class Result<T> {
  const Result();

  bool get isOk => this is Ok<T>;
  bool get isErr => this is Err<T>;

  T? get valueOrNull => switch (this) {
        Ok(:final value) => value,
        Err() => null,
      };

  AppError? get errorOrNull => switch (this) {
        Ok() => null,
        Err(:final error) => error,
      };

  R when<R>({
    required R Function(T value) ok,
    required R Function(AppError error) err,
  }) =>
      switch (this) {
        Ok(:final value) => ok(value),
        Err(:final error) => err(error),
      };
}

class Ok<T> extends Result<T> {
  final T value;
  const Ok(this.value);
}

class Err<T> extends Result<T> {
  final AppError error;
  const Err(this.error);
}

enum AppErrorKind {
  network,
  unauthorized,
  notFound,
  validation,
  server,
  unknown,
}

class AppError {
  final AppErrorKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;
  final StackTrace? stackTrace;

  const AppError({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
    this.stackTrace,
  });

  @override
  String toString() => 'AppError(${kind.name}, $statusCode): $message';
}
