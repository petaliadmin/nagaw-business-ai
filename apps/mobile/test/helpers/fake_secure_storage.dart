import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stubs the platform channel that backs `flutter_secure_storage` so unit
/// tests don't need a real Keychain / encrypted prefs.
class FakeSecureStorage {
  static const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final Map<String, String> _data = {};

  void install() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, _handle);
  }

  void uninstall() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  }

  Future<Object?> _handle(MethodCall call) async {
    final args = (call.arguments as Map?)?.cast<String, Object?>() ?? const {};
    final key = args['key'] as String?;
    switch (call.method) {
      case 'read':
        return _data[key];
      case 'readAll':
        return Map<String, String>.from(_data);
      case 'write':
        if (key != null) _data[key] = args['value'] as String? ?? '';
        return null;
      case 'delete':
        if (key != null) _data.remove(key);
        return null;
      case 'deleteAll':
        _data.clear();
        return null;
      case 'containsKey':
        return _data.containsKey(key);
      default:
        return null;
    }
  }
}

