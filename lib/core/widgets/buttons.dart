import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, destructive, warning, outline, tonal }

/// Component/Button/Primary/{Default, Pressed, Disabled, With Icon, Destructive}.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expand = true,
    this.height = 48,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool expand;
  final double height;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final status = context.statusColors;
    late final Color bg;
    late final Color fg;
    BorderSide side = BorderSide.none;
    switch (variant) {
      case AppButtonVariant.primary:
        bg = t.primary;
        fg = t.onPrimary;
      case AppButtonVariant.destructive:
        bg = status.overdue.fg;
        fg = t.surface;
      case AppButtonVariant.warning:
        bg = status.extended.fg;
        fg = t.surface;
      case AppButtonVariant.outline:
        bg = t.surface;
        fg = t.onSurfaceVariant;
        side = BorderSide(color: t.outlineVariant);
      case AppButtonVariant.tonal:
        bg = t.surfaceContainerLow;
        fg = t.onSurface;
        side = BorderSide(color: t.outline);
    }
    final textStyle = context.text.labelLarge?.copyWith(color: fg);
    final child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
              // Flexible only when the width is bounded (expand: true).
              if (expand)
                Flexible(
                  child: Text(label, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                )
              else
                Text(label, style: textStyle, maxLines: 1),
            ],
          );
    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: t.surfaceContainerHighest,
        disabledForegroundColor: t.disabled,
        minimumSize: Size(0, height),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
        side: side,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
        textStyle: textStyle,
      ),
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Compact tinted action used inside cards (e.g. "تمدید مهلت" amber button).
class SmallActionButton extends StatelessWidget {
  const SmallActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.foreground,
    required this.background,
    this.border,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color foreground;
  final Color background;
  final Color? border;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        side: border == null ? BorderSide.none : BorderSide(color: border!),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 34),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: foreground),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: context.text.labelMedium?.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 38×38 rounded back button of the top app bars (direction-aware).
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Material(
        color: t.surfaceVariant,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPressed ?? () => Navigator.of(context).maybePop(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              rtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
              color: t.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Round 40×40 icon action (bell box, header actions).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.badge = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: t.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 20, color: t.primary),
                if (badge)
                  PositionedDirectional(
                    top: 9,
                    end: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: t.error, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
