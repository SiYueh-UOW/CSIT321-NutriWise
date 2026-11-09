import 'package:flutter/material.dart';

/// Shared colors and text styles for the NutriWise Admin Portal.
/// These values match the wireframes (Claude canvas) so the real app
/// looks the same as what was designed.
class AppColors {
  static const background = Color(0xFFFAF8F3);
  static const cardBorder = Color(0xFFE7E2D8);
  static const cardAltBg = Color(0xFFF3F0E8);
  static const textPrimary = Color(0xFF1F2A24);
  static const textSecondary = Color(0xFF6B7A72);
  static const textMuted = Color(0xFF9AA69E);
  static const green = Color(0xFF3F6B52);
  static const greenDark = Color(0xFF2E5440);
  static const orange = Color(0xFFE0804A);
  static const chipBg = Color(0xFFEFE6D8);
}

class AppTextStyles {
  static const heading = TextStyle(
    fontFamily: 'Fraunces',
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontFamily: 'Inter',
    color: AppColors.textPrimary,
  );

  static const label = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w600,
    fontSize: 12,
    color: AppColors.textSecondary,
    letterSpacing: 0.3,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
    ),
    useMaterial3: true,
  );
}
