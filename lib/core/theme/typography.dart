import 'package:flutter/material.dart';

/// Font families registered in pubspec.yaml.
abstract final class AppFonts {
  static const String persian = 'BNazanin';
  static const String latin = 'Inter';
}

/// Builds the text theme from the design's text styles
/// (Display/Large, Headline/Medium, Title/Large, Body/Medium, Label/Large)
/// plus the smaller sizes the screens use (13/11/10).
///
/// B Nazanin has no Medium weight, so "medium" styles use Bold (w700) in FA.
/// Explicit `height`s keep B Nazanin's tall glyphs from clipping.
TextTheme buildTextTheme({
  required bool persian,
  required Color onSurface,
  required Color onSurfaceVariant,
}) {
  final family = persian ? AppFonts.persian : AppFonts.latin;
  final fallback = persian ? const [AppFonts.latin] : const [AppFonts.persian];
  const bold = FontWeight.w700;
  const regular = FontWeight.w400;
  final medium = persian ? FontWeight.w700 : FontWeight.w500;

  TextStyle s(double size, double lineHeight, FontWeight weight, Color color) => TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
        color: color,
        letterSpacing: 0,
      );

  return TextTheme(
    // Display/Large — 32/40 bold
    displayLarge: s(32, 40, bold, onSurface),
    displayMedium: s(28, 36, bold, onSurface),
    displaySmall: s(24, 32, bold, onSurface),
    // Headline/Medium — 20/28 bold
    headlineLarge: s(22, 30, bold, onSurface),
    headlineMedium: s(20, 28, bold, onSurface),
    headlineSmall: s(18, 26, bold, onSurface),
    // Title/Large — 18/24 bold
    titleLarge: s(18, 24, bold, onSurface),
    // App-bar titles / names (16 bold in the screens)
    titleMedium: s(16, 24, bold, onSurface),
    // Card titles (13 bold in the screens)
    titleSmall: s(13, 20, bold, onSurface),
    // Body/Medium — 14/20 regular
    bodyLarge: s(14, 22, regular, onSurface),
    bodyMedium: s(14, 20, regular, onSurface),
    // Meta lines (11 regular)
    bodySmall: s(11, 18, regular, onSurfaceVariant),
    // Label/Large — 14/20 medium (bold in FA)
    labelLarge: s(14, 20, medium, onSurface),
    // Section actions, tags (11 bold)
    labelMedium: s(11, 16, bold, onSurface),
    // Badges, nav labels (10)
    labelSmall: s(10, 15, bold, onSurfaceVariant),
  );
}
