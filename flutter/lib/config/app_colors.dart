import 'package:flutter/material.dart';

/// Centralized color palette for DALOY.
/// Inspired by FloodAlert (PegelAlarm) waterlevel alerts and Material Design 3.
class AppColors {
  AppColors._();

  // --- Primary Brand Colors (FloodAlert Hydro Blue) ---
  static const Color primary = Color(0xFF0277BD);
  static const Color primaryDark = Color(0xFF01579B);
  static const Color primaryContainer = Color(0xFFE1F5FE);
  static const Color onPrimary = Colors.white;
  static const Color onPrimaryContainer = Color(0xFF01579B);

  // --- Secondary & Accent (River Cyan) ---
  static const Color secondary = Color(0xFF0097A7);
  static const Color secondaryContainer = Color(0xFFE0F7FA);
  static const Color onSecondary = Colors.white;

  // --- Surface & Backgrounds (Crisp Ice & Slate) ---
  static const Color background = Color(0xFFF4F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEDF2F7);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);

  // --- Typography & Text Colors ---
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // --- Road Condition Status Tiers (M3 Semantic Containers) ---
  // Safe: Passable to all vehicles
  static const Color safe = Color(0xFF15803D);
  static const Color safeContainer = Color(0xFFDCFCE7);
  static const Color safeBorder = Color(0xFF86EFAC);

  // Caution: Passable to heavy vehicles only
  static const Color caution = Color(0xFFB45309);
  static const Color cautionContainer = Color(0xFFFEF3C7);
  static const Color cautionBorder = Color(0xFFFDE68A);

  // Not Passable: Impassable to all vehicles
  static const Color notPassable = Color(0xFFB91C1C);
  static const Color notPassableContainer = Color(0xFFFEE2E2);
  static const Color notPassableBorder = Color(0xFFFCA5A5);

  // --- Data Freshness Tokens ---
  static const Color fresh = Color(0xFF10B981);
  static const Color stale = Color(0xFF78716C);
  static const Color staleContainer = Color(0xFFF5F5F4);
  static const Color staleBorder = Color(0xFFD6D3D1);
  static const Color unavailable = Color(0xFF94A3B8);

  // --- Card Ambient Shadow ---
  static const Color cardShadow = Color(0x0E0F172A);
}
