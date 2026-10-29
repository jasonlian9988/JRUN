import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Type roles (revised 29 Oct): Barlow Condensed for page titles and
/// numbers, Plus Jakarta Sans for everything else. Labels are sentence
/// case; only date badges and acronyms ("GPS") stay uppercase.
class AppText {
  AppText._();

  /// Condensed number with tabular figures, for any size not covered by
  /// [telemetry] / [telemetrySm].
  static TextStyle number(double size, {Color color = AppColors.ink}) =>
      GoogleFonts.barlowCondensed(
        fontSize: size,
        height: 1.0,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Page title ("Home", "Weekly ranking", auth screen titles).
  static TextStyle get headlineLg => GoogleFonts.barlowCondensed(
        fontSize: 36,
        height: 40 / 36,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      );

  static TextStyle get headlineMd => GoogleFonts.plusJakartaSans(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      );

  /// Section title.
  static TextStyle get headlineSm => GoogleFonts.plusJakartaSans(
        fontSize: 17,
        height: 22 / 17,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      );

  /// Title of a list row (a run, an event).
  static TextStyle get rowTitle => GoogleFonts.plusJakartaSans(
        fontSize: 15,
        height: 20 / 15,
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

  /// Field label above a number ("Avg pace"), sentence case.
  static TextStyle get labelUnit => GoogleFonts.plusJakartaSans(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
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

  /// Dates, units, captions.
  static TextStyle get bodySm => GoogleFonts.plusJakartaSans(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
      );

  /// Smallest caption (chart axes, badges).
  static TextStyle get labelCaption => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      );

  /// 30px metric with tabular numerals.
  static TextStyle get telemetrySm => number(30);

  /// 48px metric with tabular numerals.
  static TextStyle get telemetry => number(48);
}
