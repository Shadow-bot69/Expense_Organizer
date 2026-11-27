import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF7657E8);
  static const Color secondary = Color(0xFF9B85F5);

  static const Color background = Color(0xFFF6F7FB);
  static const Color white = Color(0xFFFFFFFF);

  static const Color text = Color(0xFF20263A);
  static const Color grey = Color(0xFF8991A5);

  static const Color green = Color(0xFF16A36A);
  static const Color red = Color(0xFFE45B68);

  static const Color lightPurple = Color(0xFFF0ECFF);
  static const Color lightGreen = Color(0xFFE8F7EF);
  static const Color lightRed = Color(0xFFFFEEF0);
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,

      scaffoldBackgroundColor: AppColors.background,

      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
      ),

      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}