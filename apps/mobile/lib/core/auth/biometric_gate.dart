import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'biometric_lock.dart';

/// Wraps the entire app and shows a full-screen lock when [BiometricLock]
/// has flipped [BiometricLock.isLocked] to true. The user has to pass the
/// platform biometric prompt to dismiss it.
class BiometricGate extends StatelessWidget {
  final Widget child;
  const BiometricGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: BiometricLock.instance.isLocked,
      builder: (context, locked, _) {
        return Stack(
          children: [
            child,
            if (locked) const _LockOverlay(),
          ],
        );
      },
    );
  }
}

class _LockOverlay extends StatefulWidget {
  const _LockOverlay();
  @override
  State<_LockOverlay> createState() => _LockOverlayState();
}

class _LockOverlayState extends State<_LockOverlay> {
  bool _prompting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prompt());
  }

  Future<void> _prompt() async {
    if (_prompting) return;
    setState(() => _prompting = true);
    await BiometricLock.instance.authenticate();
    if (mounted) setState(() => _prompting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.backgroundDark,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline,
                  size: 64, color: AppColors.primary),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Application verrouillée',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Text(
                  'Confirmez votre identité pour continuer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMutedDark),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _prompting ? null : _prompt,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Déverrouiller'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
