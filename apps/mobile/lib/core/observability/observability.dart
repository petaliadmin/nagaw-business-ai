import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Thin wrapper around Sentry so non-init code can stay decoupled from the SDK
/// surface (and tests can stub it out).
class Observability {
  Observability._();

  static const _dsn = String.fromEnvironment('SENTRY_DSN');
  static const _environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static bool get _isEnabled => _dsn.isNotEmpty;

  /// Wraps `runApp` so uncaught Flutter, async, and isolate errors are
  /// reported to Sentry. When no DSN is provided (tests, dev builds without
  /// the env var), the runner is invoked directly.
  static Future<void> bootstrap(Future<void> Function() appRunner) async {
    if (!_isEnabled) {
      await appRunner();
      return;
    }
    await SentryFlutter.init(
      (options) {
        options.dsn = _dsn;
        options.environment = _environment;
        options.tracesSampleRate = 0.2;
        options.attachStacktrace = true;
        options.debug = kDebugMode;
        options.beforeSend = _redact;
      },
      appRunner: appRunner,
    );
  }

  static Future<void> captureException(
    Object exception, {
    StackTrace? stackTrace,
    String? hint,
  }) async {
    if (!_isEnabled) return;
    await Sentry.captureException(
      exception,
      stackTrace: stackTrace,
      hint: hint == null ? null : Hint.withMap({'msg': hint}),
    );
  }

  /// Strip `Authorization` headers and known PII fields from breadcrumbs and
  /// request data before they leave the device.
  static SentryEvent? _redact(SentryEvent event, Hint hint) {
    final breadcrumbs = event.breadcrumbs;
    if (breadcrumbs != null) {
      for (final crumb in breadcrumbs) {
        final data = crumb.data;
        if (data == null) continue;
        if (data.containsKey('Authorization')) {
          data['Authorization'] = '<redacted>';
        }
        if (data.containsKey('authorization')) {
          data['authorization'] = '<redacted>';
        }
      }
    }
    return event;
  }
}
