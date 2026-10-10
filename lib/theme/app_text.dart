import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Type roles from DESIGN.md: Lexend for headlines/metrics,
/// Plus Jakarta Sans for narrative text and labels.
class AppText {
  AppText._();

  static TextStyle get headlineLg => GoogleFonts.lexend(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.28,
        color: AppColors.ink,
      );

  static TextStyle get headlineSm => GoogleFonts.lexend(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      );

  static TextStyle get bodyMd => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: AppColors.ink,
      );

  static TextStyle get bodyMuted => bodyMd.copyWith(color: AppColors.muted);

  /// Small uppercase unit / field label (label-metric-unit).
  static TextStyle get labelUnit => GoogleFonts.plusJakartaSans(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.88,
        color: AppColors.muted,
      );

  /// Button label (label-action).
  static TextStyle get labelAction => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
        color: Colors.white,
      );

  /// Inline text link.
  static TextStyle get link => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryDark,
      );

  static TextStyle get bodySm => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
      );

  /// 10px caption label (label-caption).
  static TextStyle get labelCaption => GoogleFonts.plusJakartaSans(
        fontSize: 10,
        height: 12 / 10,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: AppColors.muted,
      );

  /// 24px metric (telemetry-metric-sm) with tabular numerals.
  static TextStyle get telemetrySm => GoogleFonts.lexend(
        fontSize: 24,
        height: 28 / 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.24,
        color: AppColors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle get headlineMd => GoogleFonts.lexend(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      );

  /// 36px metric (telemetry-metric) with tabular numerals.
  static TextStyle get telemetry => GoogleFonts.lexend(
        fontSize: 36,
        height: 40 / 36,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.72,
        color: AppColors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
