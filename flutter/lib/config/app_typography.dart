import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Centralized typography system for DALOY.
/// Alternative 1: Hybrid Academic-Utility
/// - Serif (Times New Roman) for headings, page titles, and station names
/// - Clean Sans-Serif for telemetry readings, timestamps, badges, and body
class AppTypography {
  AppTypography._();

  static const String serifFont = 'Times New Roman';
  static const List<String> serifFallbacks = ['Times', 'Georgia', 'serif'];

  static const String sansFont = 'Roboto';
  static const List<String> sansFallbacks = ['Inter', 'sans-serif'];

  // --- Display & Headings (Serif) ---
  static const TextStyle displayLarge = TextStyle(
    fontFamily: serifFont,
    fontFamilyFallback: serifFallbacks,
    fontSize: 30.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.25,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: serifFont,
    fontFamilyFallback: serifFallbacks,
    fontSize: 22.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
    height: 1.3,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: serifFont,
    fontFamilyFallback: serifFallbacks,
    fontSize: 19.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.15,
    height: 1.3,
  );

  // --- UI Elements & Card Subtitles (Sans-Serif) ---
  static const TextStyle titleMedium = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.35,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 15.0,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 13.5,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    height: 1.45,
  );

  // --- Badges, Buttons & Metadata (Sans-Serif) ---
  static const TextStyle labelLarge = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.2,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 11.0,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    letterSpacing: 0.3,
  );

  // --- Prominent Numeric Telemetry (Sans-Serif) ---
  static const TextStyle telemetryLarge = TextStyle(
    fontFamily: sansFont,
    fontFamilyFallback: sansFallbacks,
    fontSize: 26.0,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.15,
  );
}
