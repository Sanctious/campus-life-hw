import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// Card surface used by every list item (design: Component/Card/*).
/// White/navy surface, 1px outline-variant stroke, soft shadow, 16 radius.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
    this.radius = AppRadius.lg,
    this.elevated = true,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Color? borderColor;
  final double radius;
  final bool elevated;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? t.outlineVariant),
    );
    Widget card = Material(
      color: color ?? t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (elevated && !context.isDark) {
      card = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: t.onSurface.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: card,
      );
    }
    if (semanticLabel != null) {
      card = Semantics(label: semanticLabel, button: onTap != null, child: card);
    }
    return card;
  }
}

/// The 5dp coloured bar at the start edge of course/session cards.
class AccentBar extends StatelessWidget {
  const AccentBar({super.key, required this.color, this.height = 60, this.width = 5});

  final Color color;

  /// Null = stretch to the parent's height (inside a stretched Row).
  final double? height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
    );
  }
}

/// Circular icon container (bell box, notification icon box, avatar).
class IconBox extends StatelessWidget {
  const IconBox({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    this.color,
    this.background,
    this.borderColor,
    this.radius,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color? color;
  final Color? background;
  final Color? borderColor;

  /// Null = fully round.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? t.surfaceContainerLow,
        borderRadius: BorderRadius.circular(radius ?? size / 2),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color ?? t.primary),
    );
  }
}
