import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Course accent colours are *data* (stored as `color_hex`), not styling, so
/// they are parsed here rather than coming from the theme tokens.
abstract final class ColorUtils {
  static Color fromHex(String hex, {Color? fallback}) {
    var value = hex.trim().replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? (fallback ?? AppColorTokens.light.primary) : Color(parsed);
  }

  static String toHex(Color color) {
    final argb = color.toARGB32();
    final rgb = argb & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// A soft container tint of [color] for tags/badges (works in light & dark).
  static Color tint(Color color, {double alpha = 0.10}) =>
      color.withValues(alpha: alpha);
}
