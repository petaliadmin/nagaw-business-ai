import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/settings_model.dart';

const _kChannelKey = 'pref_channel';
const _kLogoKey = 'business_logo_path';
const _kNotificationsKey = 'pref_notifications';

class SettingsNotifier extends StateNotifier<SettingsModel> {
  SettingsNotifier() : super(const SettingsModel()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = SettingsModel(
      languageCode: prefs.getString('app_locale') ?? 'fr',
      preferredChannel:
          preferredChannelFromString(prefs.getString(_kChannelKey)),
      logoPath: prefs.getString(_kLogoKey),
      notificationsEnabled: prefs.getBool(_kNotificationsKey) ?? true,
    );
  }

  Future<void> setPreferredChannel(PreferredChannel channel) async {
    state = state.copyWith(preferredChannel: channel);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kChannelKey, preferredChannelToString(channel));
  }

  Future<void> setLogoPath(String? path) async {
    state = state.copyWith(logoPath: path);
    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove(_kLogoKey);
    } else {
      await prefs.setString(_kLogoKey, path);
    }
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    state = state.copyWith(notificationsEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotificationsKey, enabled);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsModel>(
        (ref) => SettingsNotifier());
