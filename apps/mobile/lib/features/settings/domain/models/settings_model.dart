enum PreferredChannel { whatsapp, email, sms }

PreferredChannel preferredChannelFromString(String? value) {
  switch (value) {
    case 'email':
      return PreferredChannel.email;
    case 'sms':
      return PreferredChannel.sms;
    case 'whatsapp':
    default:
      return PreferredChannel.whatsapp;
  }
}

String preferredChannelToString(PreferredChannel channel) {
  switch (channel) {
    case PreferredChannel.email:
      return 'email';
    case PreferredChannel.sms:
      return 'sms';
    case PreferredChannel.whatsapp:
      return 'whatsapp';
  }
}

class SettingsModel {
  final String languageCode; // 'fr' | 'wo'
  final PreferredChannel preferredChannel;
  final String? logoPath;
  final bool notificationsEnabled;

  const SettingsModel({
    this.languageCode = 'fr',
    this.preferredChannel = PreferredChannel.whatsapp,
    this.logoPath,
    this.notificationsEnabled = true,
  });

  SettingsModel copyWith({
    String? languageCode,
    PreferredChannel? preferredChannel,
    String? logoPath,
    bool? notificationsEnabled,
  }) {
    return SettingsModel(
      languageCode: languageCode ?? this.languageCode,
      preferredChannel: preferredChannel ?? this.preferredChannel,
      logoPath: logoPath ?? this.logoPath,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
