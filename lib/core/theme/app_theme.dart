import 'package:flutter/material.dart';
import 'package:meditrack/core/constants/app_colors.dart';

class AppTheme {
  static ThemeData get standardTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
    );
  }

  static ThemeData get seniorTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.seniorPrimary,
        surface: AppColors.seniorBackground,
      ),
      scaffoldBackgroundColor: AppColors.seniorBackground,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.seniorText),
        bodyMedium: TextStyle(fontSize: 18, color: AppColors.seniorText),
        titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.seniorText),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}