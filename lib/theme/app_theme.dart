import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App-wide Material theme.
///
/// Fonts (Barlow Condensed / Plus Jakarta Sans, bundled in assets/fonts/) are
/// applied per text style in app_text.dart, so no global TextTheme override is
/// needed here. Text without an AppText style falls back to the system font.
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