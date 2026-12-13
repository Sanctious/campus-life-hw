import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/l10n/l10n_ext.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

/// PIN dots (design: PinDotsRow — filled = entered digit).
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, this.error = false});

  final int length;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: context.l10n.pinDotsLabel(context.fmt.n(length), context.fmt.n(AppDefaults.pinLength)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < AppDefaults.pinLength; i++)
            Container(
              width: 14,
              height: 14,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < length ? (error ? t.error : t.primary) : t.surface,
                border: Border.all(color: i < length ? Colors.transparent : t.outline),
              ),
            ),
        ],
      ),
    );
  }
}

/// Numeric keypad (design: NumPad — 68dp round keys, 3 columns).
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> keys) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < keys.length; i++) ...[
                if (i > 0) const SizedBox(width: 28),
                keys[i],
              ],
            ],
          ),
        );
    Widget digit(int d) => _PadKey(label: context.fmt.n(d), onTap: () => onDigit(d));
    final t = context.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([digit(1), digit(2), digit(3)]),
        row([digit(4), digit(5), digit(6)]),
        row([digit(7), digit(8), digit(9)]),
        row([
          onBiometric == null
              ? const SizedBox(width: 68, height: 68)
              : _PadKey(
                  icon: Icons.fingerprint_rounded,
                  semantic: context.l10n.lockUseBiometric,
                  tinted: true,
                  onTap: onBiometric!,
                ),
          digit(0),
          _PadKey(
            icon: Icons.backspace_outlined,
            semantic: context.l10n.actionDelete,
            plain: true,
            iconColor: t.onSurfaceVariant,
            onTap: onBackspace,
          ),
        ]),
      ],
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.onTap,
    this.label,
    this.icon,
    this.semantic,
    this.tinted = false,
    this.plain = false,
    this.iconColor,
  });

  final VoidCallback onTap;
  final String? label;
  final IconData? icon;
  final String? semantic;
  final bool tinted;
  final bool plain;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = plain ? Colors.transparent : (tinted ? t.primaryContainer : t.surface);
    final border = plain ? Colors.transparent : (tinted ? t.primary.withValues(alpha: 0.3) : t.outlineVariant);
    return Semantics(
      button: true,
      label: semantic ?? label,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: CircleBorder(side: BorderSide(color: border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Center(
              child: label != null
                  ? Text(label!, style: context.text.headlineLarge)
                  : Icon(icon, size: 24, color: iconColor ?? t.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet that asks for a new PIN twice. Returns the PIN or null.
Future<String?> showSetPinSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _SetPinSheet(),
  );
}

class _SetPinSheet extends StatefulWidget {
  const _SetPinSheet();

  @override
  State<_SetPinSheet> createState() => _SetPinSheetState();
}

class _SetPinSheetState extends State<_SetPinSheet> {
  String _first = '';
  String _current = '';
  bool _confirming = false;
  bool _mismatch = false;

  void _digit(int d) {
    if (_current.length >= AppDefaults.pinLength) return;
    setState(() {
      _mismatch = false;
      _current += '$d';
    });
    if (_current.length == AppDefaults.pinLength) {
      Future<void>.delayed(const Duration(milliseconds: 150), _complete);
    }
  }

  void _complete() {
    if (!mounted) return;
    if (!_confirming) {
      setState(() {
        _first = _current;
        _current = '';
        _confirming = true;
      });
    } else if (_current == _first) {
      Navigator.of(context).pop(_current);
    } else {
      setState(() {
        _mismatch = true;
        _current = '';
        _first = '';
        _confirming = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _confirming ? l10n.pinRepeatTitle : l10n.pinNewTitle,
              style: context.text.titleMedium,
            ),
            const SizedBox(height: AppSpacing.s8),
            Text(
              _mismatch ? l10n.pinMismatch : l10n.lockSubtitle,
              style: context.text.bodySmall?.copyWith(color: _mismatch ? t.error : null),
            ),
            const SizedBox(height: AppSpacing.s20),
            PinDots(length: _current.length, error: _mismatch),
            const SizedBox(height: AppSpacing.s24),
            PinPad(
              onDigit: _digit,
              onBackspace: () => setState(() {
                if (_current.isNotEmpty) _current = _current.substring(0, _current.length - 1);
              }),
            ),
          ],
        ),
      ),
    );
  }
}
