import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF3F3A99);
  static const secondary = Color(0xFF5B6B9E);
  static const accent = Color(0xFF7C5CBF);
  static const success = Color(0xFF2E7D32);
  static const warning = Color(0xFF9A6700);
  static const error = Color(0xFFC62828);
  static const info = Color(0xFF1565C0);
}

abstract final class AppTheme {
  static final light = ThemeData(
    useMaterial3: true,
    fontFamily: 'Figtree',
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      tertiary: AppColors.accent,
      error: AppColors.error,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
