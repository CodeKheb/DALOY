import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_typography.dart';

/// User-selectable appearance mode, defaulting to the OS system setting.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

/// Centralized Material 3 (Material You) Light and Dark themes for DALOY.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _build(DaloyColors.light, Brightness.light);
  static ThemeData get darkTheme => _build(DaloyColors.dark, Brightness.dark);

  static ThemeData _build(DaloyColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryContainer,
      onPrimaryContainer: c.onPrimaryContainer,
      secondary: isDark ? const Color(0xFFB8C9D6) : const Color(0xFF4F616E),
      onSecondary: isDark ? const Color(0xFF21323E) : const Color(0xFFFFFFFF),
      secondaryContainer: c.secondaryContainer,
      onSecondaryContainer: c.onSecondaryContainer,
      error: c.notPassable,
      onError: isDark ? const Color(0xFF690005) : const Color(0xFFFFFFFF),
      errorContainer: c.notPassableContainer,
      onErrorContainer: c.notPassable,
      surface: c.surface,
      onSurface: c.onSurface,
      surfaceContainerLow: c.surfaceLow,
      surfaceContainer: c.surfaceLow,
      surfaceContainerHigh: c.surfaceHigh,
      surfaceContainerHighest: c.surfaceHighest,
      onSurfaceVariant: c.onSurfaceVariant,
      outline: c.textMuted,
      outlineVariant: c.outlineVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: c.surface,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      extensions: [c],
      textTheme: TextTheme(
        displayLarge: AppTypography.displayLarge.copyWith(color: c.onSurface),
        headlineMedium:
            AppTypography.headlineMedium.copyWith(color: c.onSurface),
        titleLarge: AppTypography.titleLarge.copyWith(color: c.onSurface),
        titleMedium: AppTypography.titleMedium.copyWith(color: c.onSurface),
        bodyLarge: AppTypography.bodyLarge.copyWith(color: c.onSurfaceVariant),
        bodyMedium:
            AppTypography.bodyMedium.copyWith(color: c.onSurfaceVariant),
        labelLarge: AppTypography.labelLarge.copyWith(color: c.onSurface),
        labelMedium:
            AppTypography.labelMedium.copyWith(color: c.onSurfaceVariant),
        labelSmall: AppTypography.labelSmall.copyWith(color: c.textMuted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.titleLarge.copyWith(color: c.onSurface),
        iconTheme: IconThemeData(color: c.onSurface, size: 24),
      ),
      cardTheme: CardThemeData(
        color: c.surfaceLow,
        elevation: isDark ? 0 : AppSizes.cardElevation,
        shadowColor: c.cardShadow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSizes.cardBorderRadius,
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(
        color: c.outlineVariant.withValues(alpha: 0.6),
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        textColor: c.onSurface,
        iconColor: c.onSurfaceVariant,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.onPrimary;
          return c.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.primary;
          return c.surfaceHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return c.outlineVariant;
        }),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.secondaryContainer;
            }
            return c.surfaceLow;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return c.onSecondaryContainer;
            }
            return c.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: c.outlineVariant),
          ),
          textStyle: const WidgetStatePropertyAll(AppTypography.labelMedium),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          shape: const StadiumBorder(),
          textStyle: AppTypography.labelLarge,
        ),
      ),
    );
  }
}
