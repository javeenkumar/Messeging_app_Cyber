import 'package:flutter/material.dart';

/// Centralized color palette for SafeShare.
/// Follows the "Defense-Grade White" specification from DESIGN.md:
/// High-contrast clinical minimalism with razor-sharp hairline borders,
/// pure optical whites, deep navy-slate typography, and clear semantic accents.
class AppColors {
  AppColors._();

  // Architectural Canvas & Neutral Surfaces
  static const Color background = Color(0xFFF8F9FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceBase = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF8FAFC);
  static const Color surfaceSubtle = Color(0xFFF1F5F9);
  static const Color surfaceElevated = Color(0xFFFFFFFF);

  // Surface Containers
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFEFF4FF);
  static const Color surfaceContainer = Color(0xFFE5EEFF);
  static const Color surfaceContainerHigh = Color(0xFFDCE9FF);
  static const Color surfaceContainerHighest = Color(0xFFD3E4FE);
  static const Color surfaceVariant = Color(0xFFD3E4FE);
  static const Color surfaceDim = Color(0xFFCBDBF5);

  // Typography & Readability Tiers
  static const Color textPrimary = Color(0xFF090D16);
  static const Color textHeading = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textTertiary = Color(0xFF94A3B8);

  // Hairline Structural Borders
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Primary Action & Telemetry Accents
  static const Color primary = Color(0xFF006194);
  static const Color primaryContainer = Color(0xFF007BB9);
  static const Color primaryHover = Color(0xFF004B73);
  static const Color primarySubtle = Color(0xFFEFF4FF);
  static const Color primaryFixed = Color(0xFFCCE5FF);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Secondary Accents
  static const Color secondary = Color(0xFF006780);
  static const Color secondaryContainer = Color(0xFF76DCFF);

  // Semantic Status: Safe / Clean
  static const Color safeGreen = Color(0xFF16A34A);
  static const Color safeGreenDeep = Color(0xFF059669);
  static const Color safeGreenBg = Color(0xFFF0FDF4);
  static const Color safeGreenBorder = Color(0xFFBBF7D0);

  // Semantic Status: Suspicious / Anomaly / Caution
  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningAmberDeep = Color(0xFFB45309);
  static const Color warningAmberBg = Color(0xFFFFFBEB);
  static const Color warningAmberBorder = Color(0xFFFDE68A);

  // Semantic Status: Malicious / Blocked Threat
  static const Color alertRed = Color(0xFFDC2626);
  static const Color alertRedDeep = Color(0xFFB91C1C);
  static const Color alertRedBg = Color(0xFFFEF2F2);
  static const Color alertRedBorder = Color(0xFFFECACA);

  // Semantic Status: Incomplete / Unscanned
  static const Color neutralGray = Color(0xFF64748B);
  static const Color neutralGrayBg = Color(0xFFF8FAFC);
  static const Color neutralGrayBorder = Color(0xFFE2E8F0);
}
