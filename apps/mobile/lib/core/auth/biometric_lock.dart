import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tracks app lifecycle and prompts biometric re-auth when the app comes
/// back to the foreground after being in the background long enough.
///
/// "Long enough" defaults to 5 minutes. The threshold and the on/off toggle
/// are persisted in [SharedPreferences] so the user can flip it from
/// Settings.
class BiometricLock with WidgetsBindingObserver {
  BiometricLock._();
  static final BiometricLock instance = BiometricLock._();

  static const _enabledKey = 'biometric_lock_enabled';
  static const _thresholdSeconds = 5 * 60;

  final LocalAuthentication _auth = LocalAuthentication();
  final ValueNotifier<bool> isLocked = ValueNotifier(false);

  DateTime? _backgroundedAt;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> dispose() async {
    if (!_started) return;
    WidgetsBinding.instance.removeObserver(this);
    _started = false;
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  Future<bool> deviceSupportsBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final supported = await _auth.isDeviceSupported();
      return canCheck && supported;
    } on Object {
      return false;
    }
  }

  /// Show the biometric prompt. Returns true if the user authenticated.
  Future<bool> authenticate({String reason = 'Déverrouiller Nagaw'}) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (ok) isLocked.value = false;
      return ok;
    } on Object catch (e, st) {
      if (kDebugMode) debugPrint('biometric auth failed: $e\n$st');
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt = DateTime.now();
        break;
      case AppLifecycleState.resumed:
        unawaited(_maybeLock());
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _maybeLock() async {
    final at = _backgroundedAt;
    _backgroundedAt = null;
    if (at == null) return;

    if (!await isEnabled()) return;
    if (DateTime.now().difference(at).inSeconds < _thresholdSeconds) return;

    isLocked.value = true;
  }
}
