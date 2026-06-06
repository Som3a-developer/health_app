import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF2ECC8F);
  static const Color primaryDark = Color(0xFF27AE78);
  static const Color background = Color(0xFFF2F4F7);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF8A8FA3);
  static const Color caloriesColor = Color(0xFFE07B54);
  static const Color runningColor = Color(0xFFE07B54);
  static const Color activityColor = Color(0xFF9B8FE8);
  static const Color stepsColor = Color(0xFF2ECC8F);
  static const Color progressBackground = Color(0xFFE8EDF2);
}

class AppTheme {
  static ThemeData get theme => ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        fontFamily: 'SF Pro Display',
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          surface: AppColors.cardBackground,
        ),
        cardTheme: CardThemeData(
          color: AppColors.cardBackground,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
