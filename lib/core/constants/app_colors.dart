import 'package:flutter/material.dart';

/// Centralized color palette for SafeShare.
/// Follows the restrained, editorial cybersecurity palette specified in the design guide.
class AppColors {
  AppColors._();

  // Background and Surfaces
  static const Color background = Color(0xFFF7F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFFFFFFF);

  // Typography
  static const Color textPrimary = Color(0xFF20242B);
  static const Color textSecondary = Color(0xFF687180);
  static const Color textTertiary = Color(0xFF9CA3AF);

  // Borders and Dividers
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFF0F2F5);

  // Brand / Primary Action
  static const Color primary = Color(0xFF2457C5);
  static const Color primaryHover = Color(0xFF1E48A5);
  static const Color primarySubtle = Color(0xFFEEF2FC);

  // Semantic Alert: High-risk / Suspicious
  static const Color alertRed = Color(0xFFB42318);
  static const Color alertRedBg = Color(0xFFFEF3F2);
  static const Color alertRedBorder = Color(0xFFFECDCA);

  // Semantic Warning: Caution
  static const Color warningAmber = Color(0xFF946200);
  static const Color warningAmberBg = Color(0xFFFEF7C3);
  static const Color warningAmberBorder = Color(0xFFFDE68A);

  // Semantic Status: Positive / No known threat detected
  static const Color safeGreen = Color(0xFF28744A);
  static const Color safeGreenBg = Color(0xFFE7F6EC);
  static const Color safeGreenBorder = Color(0xFFA6E3BA);

  // Neutral / Not Scanned / Informational
  static const Color neutralGray = Color(0xFF4B5563);
  static const Color neutralGrayBg = Color(0xFFF3F4F6);
  static const Color neutralGrayBorder = Color(0xFFE5E7EB);
}
