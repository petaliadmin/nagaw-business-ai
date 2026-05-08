import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/biometric_lock.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/l10n/locale_provider.dart';
import '../../../../core/offline/offline_cache.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/models/settings_model.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SectionTitle(title: l10n.settingsLanguage),
          _Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'fr',
                  groupValue: locale.languageCode,
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(localeProvider.notifier).setLocale(Locale(v));
                    }
                  },
                  title: Text(l10n.settingsLanguageFr),
                ),
                const Divider(height: 1, color: AppColors.borderDark),
                RadioListTile<String>(
                  value: 'wo',
                  groupValue: locale.languageCode,
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(localeProvider.notifier).setLocale(Locale(v));
                    }
                  },
                  title: Text(l10n.settingsLanguageWo),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionTitle(title: l10n.settingsPreferredChannel),
          _Card(
            child: Column(
              children: PreferredChannel.values.map((c) {
                return RadioListTile<PreferredChannel>(
                  value: c,
                  groupValue: settings.preferredChannel,
                  onChanged: (v) {
                    if (v != null) {
                      ref
                          .read(settingsProvider.notifier)
                          .setPreferredChannel(v);
                    }
                  },
                  title: Text(_channelLabel(l10n, c)),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionTitle(title: l10n.settingsBusinessLogo),
          _Card(
            child: ListTile(
              leading: const Icon(Icons.image_outlined,
                  color: AppColors.primary),
              title: Text(settings.logoPath ?? l10n.settingsLogoUpload),
              trailing: const Icon(Icons.upload_outlined),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.settingsLogoUpload)),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Card(
            child: Column(
              children: [
                _BiometricToggle(),
                const Divider(height: 1, color: AppColors.borderDark),
                // ── Dark mode ──────────────────────────────────────────────
                SwitchListTile(
                  value: themeMode == ThemeMode.dark,
                  onChanged: (_) =>
                      ref.read(themeModeProvider.notifier).toggle(),
                  title: Text(l10n.settingsDarkMode),
                  subtitle: Text(
                    l10n.settingsDarkModeDesc,
                    style: const TextStyle(color: AppColors.textMutedDark),
                  ),
                  secondary: Icon(
                    themeMode == ThemeMode.dark
                        ? Icons.dark_mode
                        : Icons.light_mode_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const Divider(height: 1, color: AppColors.borderDark),
                // ── Notifications ──────────────────────────────────────────
                SwitchListTile(
                  value: settings.notificationsEnabled,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .setNotificationsEnabled(v),
                  title: Text(l10n.settingsNotifications),
                  subtitle: Text(
                    l10n.settingsNotificationsDesc,
                    style: const TextStyle(color: AppColors.textMutedDark),
                  ),
                  secondary: const Icon(Icons.notifications_outlined,
                      color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_off_outlined,
                      color: AppColors.textMutedDark),
                  title: Text(l10n.settingsOfflineActions),
                  subtitle: Text(l10n.settingsOfflineActionsDesc),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/offline-actions'),
                ),
                const Divider(height: 1, color: AppColors.borderDark),
                // ── Clear cache ────────────────────────────────────────────
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined,
                      color: AppColors.textMutedDark),
                  title: Text(l10n.settingsClearCache),
                  trailing:
                      const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () => _clearCache(context, l10n),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionTitle(title: l10n.settingsAccount),
          _Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout,
                      color: AppColors.textMutedDark),
                  title: Text(l10n.actionLogout),
                  onTap: () async {
                    await ref.read(authStateProvider.notifier).logout();
                    if (context.mounted) context.go('/auth/phone');
                  },
                ),
                const Divider(height: 1, color: AppColors.borderDark),
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: AppColors.error),
                  title: Text(
                    l10n.settingsDeleteAccount,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  onTap: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCache(BuildContext context, AppLocalizations l10n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text(l10n.settingsClearCache),
        content: Text(l10n.settingsClearCacheConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await OfflineCache.instance.clearAll();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.settingsClearCacheSuccess),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardDark,
        title: Text(l10n.settingsDeleteAccount),
        content: Text(l10n.settingsDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authStateProvider.notifier).logout();
      if (context.mounted) context.go('/auth/phone');
    }
  }

  String _channelLabel(AppLocalizations l10n, PreferredChannel c) {
    switch (c) {
      case PreferredChannel.whatsapp:
        return l10n.settingsChannelWhatsapp;
      case PreferredChannel.email:
        return l10n.settingsChannelEmail;
      case PreferredChannel.sms:
        return l10n.settingsChannelSms;
    }
  }
}

class _BiometricToggle extends StatefulWidget {
  @override
  State<_BiometricToggle> createState() => _BiometricToggleState();
}

class _BiometricToggleState extends State<_BiometricToggle> {
  bool? _enabled;
  bool _supported = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final supported =
        await BiometricLock.instance.deviceSupportsBiometrics();
    final enabled = await BiometricLock.isEnabled();
    if (mounted) {
      setState(() {
        _supported = supported;
        _enabled = enabled;
      });
    }
  }

  Future<void> _toggle(BuildContext context, bool value) async {
    if (value) {
      // Require an actual successful biometric prompt before enabling, so the
      // user doesn't lock themselves out if biometrics aren't enrolled.
      final l10n = AppLocalizations.of(context)!;
      final ok = await BiometricLock.instance
          .authenticate(reason: l10n.settingsBiometric);
      if (!ok) return;
    }
    await BiometricLock.setEnabled(value);
    if (mounted) setState(() => _enabled = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled ?? false;
    final l10n = AppLocalizations.of(context)!;
    return SwitchListTile(
      value: enabled,
      onChanged: _supported && _enabled != null
          ? (v) => _toggle(context, v)
          : null,
      title: Text(l10n.settingsBiometric),
      subtitle: Text(
        _supported ? l10n.settingsBiometricDesc : l10n.commonNoData,
        style: const TextStyle(color: AppColors.textMutedDark),
      ),
      secondary: const Icon(Icons.fingerprint, color: AppColors.primary),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textMutedDark,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: child,
    );
  }
}
