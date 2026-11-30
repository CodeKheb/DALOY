import 'package:flutter/material.dart';

/// Material 3 (Material You) hydro-seeded tonal color tokens for DALOY.
///
/// Accessed via `context.daloyColors` (falls back to [DaloyColors.light] when
/// no [ThemeExtension] is registered, e.g. in isolated widget tests).
@immutable
class DaloyColors extends ThemeExtension<DaloyColors> {
  final Color surface;
  final Color surfaceLow;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color outlineVariant;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color safe;
  final Color safeContainer;
  final Color caution;
  final Color cautionContainer;
  final Color notPassable;
  final Color notPassableContainer;
  final Color stale;
  final Color staleContainer;
  final Color unavailable;
  final Color fresh;
  final Color cardShadow;
  final Color overlayShadow;
  final Color mapCasing;
  final Color mapMutedRoad;

  const DaloyColors({
    required this.surface,
    required this.surfaceLow,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.outlineVariant,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.safe,
    required this.safeContainer,
    required this.caution,
    required this.cautionContainer,
    required this.notPassable,
    required this.notPassableContainer,
    required this.stale,
    required this.staleContainer,
    required this.unavailable,
    required this.fresh,
    required this.cardShadow,
    required this.overlayShadow,
    required this.mapCasing,
    required this.mapMutedRoad,
  });

  static const DaloyColors light = DaloyColors(
    surface: Color(0xFFF7FAFD),
    surfaceLow: Color(0xFFEFF5FB),
    surfaceHigh: Color(0xFFE3EEF8),
    surfaceHighest: Color(0xFFD9E6F2),
    outlineVariant: Color(0xFFC1C7CE),
    onSurface: Color(0xFF171C20),
    onSurfaceVariant: Color(0xFF41484D),
    textMuted: Color(0xFF6D767D),
    primary: Color(0xFF006494),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFCBE6FF),
    onPrimaryContainer: Color(0xFF001E30),
    secondaryContainer: Color(0xFFD4E4F2),
    onSecondaryContainer: Color(0xFF0F1D27),
    safe: Color(0xFF146C2E),
    safeContainer: Color(0xFFC4EED0),
    caution: Color(0xFF9A4D00),
    cautionContainer: Color(0xFFFFDFBA),
    notPassable: Color(0xFFBA1A1A),
    notPassableContainer: Color(0xFFFFDAD6),
    stale: Color(0xFF9A4D00),
    staleContainer: Color(0xFFEFECE6),
    unavailable: Color(0xFF6D767D),
    fresh: Color(0xFF006A60),
    cardShadow: Color(0x29001E30),
    overlayShadow: Color(0x1F001E30),
    mapCasing: Color(0xFFFFFFFF),
    mapMutedRoad: Color(0xFF64748B),
  );

  static const DaloyColors dark = DaloyColors(
    surface: Color(0xFF101418),
    surfaceLow: Color(0xFF181C20),
    surfaceHigh: Color(0xFF22272D),
    surfaceHighest: Color(0xFF2C3138),
    outlineVariant: Color(0xFF41474D),
    onSurface: Color(0xFFE0E3E8),
    onSurfaceVariant: Color(0xFFC1C7CE),
    textMuted: Color(0xFF8B9198),
    primary: Color(0xFF8ECDFF),
    onPrimary: Color(0xFF00344F),
    primaryContainer: Color(0xFF004B70),
    onPrimaryContainer: Color(0xFFCBE6FF),
    secondaryContainer: Color(0xFF354958),
    onSecondaryContainer: Color(0xFFD4E4F2),
    safe: Color(0xFF6DD58C),
    safeContainer: Color(0xFF0F381E),
    caution: Color(0xFFFFB95C),
    cautionContainer: Color(0xFF472A00),
    notPassable: Color(0xFFFFB4AB),
    notPassableContainer: Color(0xFF5C1111),
    stale: Color(0xFFFFB95C),
    staleContainer: Color(0xFF2A2722),
    unavailable: Color(0xFF8B9198),
    fresh: Color(0xFF53DBC9),
    cardShadow: Colors.transparent,
    overlayShadow: Colors.transparent,
    mapCasing: Color(0xFF101418),
    mapMutedRoad: Color(0xFF8B9198),
  );

  @override
  DaloyColors copyWith({
    Color? surface,
    Color? surfaceLow,
    Color? surfaceHigh,
    Color? surfaceHighest,
    Color? outlineVariant,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? textMuted,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? safe,
    Color? safeContainer,
    Color? caution,
    Color? cautionContainer,
    Color? notPassable,
    Color? notPassableContainer,
    Color? stale,
    Color? staleContainer,
    Color? unavailable,
    Color? fresh,
    Color? cardShadow,
    Color? overlayShadow,
    Color? mapCasing,
    Color? mapMutedRoad,
  }) {
    return DaloyColors(
      surface: surface ?? this.surface,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      surfaceHighest: surfaceHighest ?? this.surfaceHighest,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      safe: safe ?? this.safe,
      safeContainer: safeContainer ?? this.safeContainer,
      caution: caution ?? this.caution,
      cautionContainer: cautionContainer ?? this.cautionContainer,
      notPassable: notPassable ?? this.notPassable,
      notPassableContainer: notPassableContainer ?? this.notPassableContainer,
      stale: stale ?? this.stale,
      staleContainer: staleContainer ?? this.staleContainer,
      unavailable: unavailable ?? this.unavailable,
      fresh: fresh ?? this.fresh,
      cardShadow: cardShadow ?? this.cardShadow,
      overlayShadow: overlayShadow ?? this.overlayShadow,
      mapCasing: mapCasing ?? this.mapCasing,
      mapMutedRoad: mapMutedRoad ?? this.mapMutedRoad,
    );
  }

  @override
  DaloyColors lerp(covariant ThemeExtension<DaloyColors>? other, double t) {
    if (other is! DaloyColors) return this;
    return DaloyColors(
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t) ?? surfaceLow,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t) ?? surfaceHigh,
      surfaceHighest:
          Color.lerp(surfaceHighest, other.surfaceHighest, t) ?? surfaceHighest,
      outlineVariant:
          Color.lerp(outlineVariant, other.outlineVariant, t) ?? outlineVariant,
      onSurface: Color.lerp(onSurface, other.onSurface, t) ?? onSurface,
      onSurfaceVariant: Color.lerp(onSurfaceVariant, other.onSurfaceVariant, t) ??
          onSurfaceVariant,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t) ??
              primaryContainer,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t) ??
              onPrimaryContainer,
      secondaryContainer:
          Color.lerp(secondaryContainer, other.secondaryContainer, t) ??
              secondaryContainer,
      onSecondaryContainer:
          Color.lerp(onSecondaryContainer, other.onSecondaryContainer, t) ??
              onSecondaryContainer,
      safe: Color.lerp(safe, other.safe, t) ?? safe,
      safeContainer:
          Color.lerp(safeContainer, other.safeContainer, t) ?? safeContainer,
      caution: Color.lerp(caution, other.caution, t) ?? caution,
      cautionContainer:
          Color.lerp(cautionContainer, other.cautionContainer, t) ??
              cautionContainer,
      notPassable: Color.lerp(notPassable, other.notPassable, t) ?? notPassable,
      notPassableContainer:
          Color.lerp(notPassableContainer, other.notPassableContainer, t) ??
              notPassableContainer,
      stale: Color.lerp(stale, other.stale, t) ?? stale,
      staleContainer:
          Color.lerp(staleContainer, other.staleContainer, t) ?? staleContainer,
      unavailable: Color.lerp(unavailable, other.unavailable, t) ?? unavailable,
      fresh: Color.lerp(fresh, other.fresh, t) ?? fresh,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t) ?? cardShadow,
      overlayShadow:
          Color.lerp(overlayShadow, other.overlayShadow, t) ?? overlayShadow,
      mapCasing: Color.lerp(mapCasing, other.mapCasing, t) ?? mapCasing,
      mapMutedRoad:
          Color.lerp(mapMutedRoad, other.mapMutedRoad, t) ?? mapMutedRoad,
    );
  }
}

/// Convenience accessors for theme-resolved [DaloyColors] and brightness.
extension DaloyThemeContext on BuildContext {
  DaloyColors get daloyColors =>
      Theme.of(this).extension<DaloyColors>() ?? DaloyColors.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
