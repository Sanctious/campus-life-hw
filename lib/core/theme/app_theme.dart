import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'status_colors.dart';
import 'typography.dart';

/// Material 3 themes built from the Figcraft Light/Dark tokens.
abstract final class AppTheme {
  static ThemeData light({required bool persian}) =>
      _build(AppColorTokens.light, Brightness.light, persian);

  static ThemeData dark({required bool persian}) =>
      _build(AppColorTokens.dark, Brightness.dark, persian);

  static ThemeData _build(AppColorTokens t, Brightness brightness, bool persian) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.primary,
      onPrimary: t.onPrimary,
      primaryContainer: t.primaryContainer,
      onPrimaryContainer: t.onPrimaryContainer,
      secondary: t.secondary,
      onSecondary: t.onPrimary,
      tertiary: t.tertiary,
      onTertiary: t.onPrimary,
      error: t.error,
      onError: t.onPrimary,
      surface: t.surface,
      onSurface: t.onSurface,
      onSurfaceVariant: t.onSurfaceVariant,
      surfaceContainerLowest: t.surfaceContainerLowest,
      surfaceContainerLow: t.surfaceContainerLow,
      surfaceContainer: t.surfaceContainer,
      surfaceContainerHigh: t.surfaceContainerHigh,
      surfaceContainerHighest: t.surfaceContainerHighest,
      outline: t.outline,
      outlineVariant: t.outlineVariant,
      scrim: t.scrim,
    );
    final textTheme = buildTextTheme(
      persian: persian,
      onSurface: t.onSurface,
      onSurfaceVariant: t.onSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      fontFamily: persian ? AppFonts.persian : AppFonts.latin,
      fontFamilyFallback: persian ? const [AppFonts.latin] : const [AppFonts.persian],
      textTheme: textTheme,
      dividerColor: t.outlineVariant,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[t, StatusColors.fromTokens(t)],
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: t.primary,
        foregroundColor: t.onPrimary,
        elevation: 2,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.onSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: t.surface),
        actionTextColor: brightness == Brightness.light ? t.primaryContainer : t.primary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? t.onPrimary : t.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? t.primary : t.surfaceVariant,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? t.primary : t.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? t.success : Colors.transparent,
        ),
        side: BorderSide(color: t.disabled, width: 1.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.xs)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: t.tertiary,
        inactiveTrackColor: t.surfaceContainerHighest,
        thumbColor: t.tertiary,
        overlayColor: t.tertiary.withValues(alpha: 0.12),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: t.primary,
        linearTrackColor: t.surfaceContainerHighest,
      ),
      dividerTheme: DividerThemeData(color: t.outlineVariant, thickness: 1, space: 1),
      popupMenuTheme: PopupMenuThemeData(
        color: t.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
          side: BorderSide(color: t.outlineVariant),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.primary,
        selectionColor: t.primary.withValues(alpha: 0.25),
        selectionHandleColor: t.primary,
      ),
    );
  }
}

/// Convenience accessors used by every widget (no hard-coded colours).
extension ThemeContextX on BuildContext {
  AppColorTokens get tokens => Theme.of(this).extension<AppColorTokens>()!;
  StatusColors get statusColors => Theme.of(this).extension<StatusColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
