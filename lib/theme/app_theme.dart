import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App-wide Material theme.
///
/// Fonts (Lexend / Plus Jakarta Sans) are applied per text style in
/// app_text.dart, so no global TextTheme override is needed here.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.canvas,
    );
  }
}