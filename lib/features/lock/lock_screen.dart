import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers.dart';
import '../../services/lock_service.dart';
import 'lock_controller.dart';
import 'pin_pad.dart';

/// SCR_Sup_06_LockScreen: 4-digit PIN + optional biometric unlock.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _pin = '';
  bool _error = false;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final settings = ref.read(settingsProvider);
    if (!settings.biometricEnabled) return;
    final available = await ref.read(lockServiceProvider).canUseBiometrics();
    if (!mounted) return;
    setState(() => _biometricAvailable = available);
    if (available) await _biometric();
  }

  Future<void> _biometric() async {
    final ok = await ref.read(lockServiceProvider).authenticate(context.l10n.lockBiometricReason);
    if (ok && mounted) ref.read(lockControllerProvider.notifier).unlock();
  }

  void _digit(int d) {
    if (_pin.length >= AppDefaults.pinLength) return;
    setState(() {
      _error = false;
      _pin += '$d';
    });
    if (_pin.length == AppDefaults.pinLength) {
      final hash = ref.read(settingsProvider).pinHash;
      if (LockService.verifyPin(_pin, hash)) {
        ref.read(lockControllerProvider.notifier).unlock();
      } else {
        Future<void>.delayed(const Duration(milliseconds: 250), () {
          if (mounted) {
            setState(() {
              _pin = '';
              _error = true;
            });
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: t.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(32, 28, 32, 36),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: t.surface,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: t.outlineVariant),
                    ),
                    child: Image.asset('assets/images/logo.png'),
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(l10n.lockTitle, style: context.text.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    _error ? l10n.lockWrongPin : l10n.lockSubtitle,
                    style: context.text.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: _error ? t.error : t.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  PinDots(length: _pin.length, error: _error),
                  const SizedBox(height: AppSpacing.s32),
                  PinPad(
                    onDigit: _digit,
                    onBackspace: () => setState(() {
                      if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
                    }),
                    onBiometric: _biometricAvailable ? _biometric : null,
                  ),
                  if (_biometricAvailable) ...[
                    const SizedBox(height: AppSpacing.s12),
                    Material(
                      color: t.primaryContainer,
                      shape: StadiumBorder(side: BorderSide(color: t.primary.withValues(alpha: 0.3))),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: _biometric,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.fingerprint_rounded, color: t.primary, size: 20),
                              const SizedBox(width: 10),
                              Text(
                                l10n.lockUseBiometric,
                                style: context.text.titleSmall?.copyWith(color: t.primary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
