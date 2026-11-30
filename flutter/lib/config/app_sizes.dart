import 'package:flutter/material.dart';

/// Centralized dimensions, spacing scale, Material 3 border radii, and elevation tokens for DALOY.
class AppSizes {
  AppSizes._();

  // --- Spacious & Breathy Layout Grid ---
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 20.0; // Standard screen padding and card margin
  static const double spaceXl = 24.0;
  static const double space2Xl = 32.0;

  // --- Screen & Card Dimensions ---
  static const double screenMargin = 20.0;
  static const double cardPadding = 20.0;
  static const double cardGap = 16.0;
  static const double miniMapHeight = 125.0;

  // --- Material 3 Border Radii ---
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusFab = 16.0; // Expressive squircle FABs
  static const double radiusStrip = 16.0; // Telemetry strips & mini-maps
  static const double radiusLg = 22.0; // Expressive M3 card radius
  static const double radiusPill = 20.0; // Badge & filter pill radius
  static const double radiusSheet = 28.0; // Modal / floating sheet radius

  static const BorderRadius cardBorderRadius =
      BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius pillBorderRadius =
      BorderRadius.all(Radius.circular(radiusPill));
  static const BorderRadius fabBorderRadius =
      BorderRadius.all(Radius.circular(radiusFab));
  static const BorderRadius stripBorderRadius =
      BorderRadius.all(Radius.circular(radiusStrip));
  static const BorderRadius sheetBorderRadius =
      BorderRadius.vertical(top: Radius.circular(radiusSheet));

  // --- Elevation & Borders ---
  static const double cardElevation = 3.0;
  static const double borderWidth = 1.0;

  // --- Icon Sizes ---
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double iconXl = 32.0;
}
