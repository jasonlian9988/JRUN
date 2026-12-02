import 'package:flutter/material.dart';

/// Colours taken from DESIGN.md ("Kinetic Amber").
/// The prose palette is used for the brand colours; the Material-style
/// tokens in the YAML header are only used where the prose has no value
/// (primaryDark for text links, error for form errors).
class AppColors {
  AppColors._();

  // Surfaces
  static const canvas = Color(0xFFFAF7F1); // warm cream base
  static const surface = Color(0xFFFFFFFF);
  static const tint = Color(0xFFFDEFE2); // light amber tint
  static const hairline = Color(0xFFF0E7DC);

  // Brand
  static const primary = Color(0xFFDE8A46); // amber
  static const primaryDark = Color(0xFF914C09); // YAML "primary"
  static const secondary = Color(0xFF4E9F6E); // sage green
  static const coral = Color(0xFFE06D53); // pause / stop / warnings only

  // Text
  static const ink = Color(0xFF2B2420);
  static const muted = Color(0xFF6B6158); // darkened 29 Oct for contrast
  static const mutedSoft = Color(0x996B6158); // muted @ 60%

  // Leaderboard medals (rank 1, 2, 3). Number on gold and silver: ink; on bronze: white.
  static const medalGold = Color(0xFFD9A91E);
  static const medalSilver = Color(0xFFA7ADB4);
  static const medalBronze = Color(0xFFA8693A);

  // Feedback
  static const error = Color(0xFFBA1A1A); // YAML "error"

  // Borders and shadows (alpha pre-computed to avoid withOpacity)
  static const outlineSoft = Color(0x66D9C2B4); // outline-variant @ 40%
  static const outlineVariant = Color(0xFFD9C2B4);
  static const onSurfaceVariant = Color(0xFF534439); // inactive nav items
  static const surfaceLow = Color(0xFFFFF1EA); // avatar background
  static const errorSoft = Color(0xCCBA1A1A); // error @ 80%
  static const dividerSoft = Color(0x33D9C2B4); // outline-variant @ 20%
  static const statDivider = Color(0x4DD9C2B4); // outline-variant @ 30%
  static const amberBorder = Color(0x14DE8A46); // primary @ 8%
  static const avatarBorder = Color(0x33DE8A46); // primary @ 20%
  static const primaryFill = Color(0x2EDE8A46); // primary @ 18%, area under a pace line
  static const sageTint = Color(0x1F4E9F6E); // secondary @ 12%, "open" pills
  static const coralTint = Color(0x1FE06D53); // coral @ 12%, "cancelled" pills
  static const errorTint = Color(0x14BA1A1A); // error @ 8%, form error banner
  static const shadowInk4 = Color(0x0A2B2420);
  static const shadowInk2 = Color(0x052B2420);
  static const shadowAmber35 = Color(0x59DE8A46);

  // Celebration overlay after a save (achievement unlocked / new record).
  static const primaryLight = Color(0xFFF6B26B); // light amber
  static const celebrationScrim = Color(0xC724140A); // dark brown @ 78%
  static const celebrationGlow = Color(0x8CDE8A46); // primary @ 55%
  static const celebrationGlowEdge = Color(0x00DE8A46); // primary @ 0%
  static const celebrationShine = Color(0xBFFFFFFF); // white @ 75%
  static const celebrationShineEdge = Color(0x00FFFFFF); // white @ 0%

  /// Confetti and streamers: about half app colours (amber, light amber,
  /// cream, dark amber, white) and half accent colours, so the burst does not
  /// look all one colour. The accents are used nowhere else.
  static const List<Color> confettiTheme = [
    primary,
    primaryLight,
    tint,
    primaryDark,
    surface,
  ];
  static const List<Color> confettiAccent = [
    Color(0xFF2FB7A3), // teal
    Color(0xFF3D7BF0), // blue
    Color(0xFFE8527A), // pink
    Color(0xFF7BC043), // green
    Color(0xFF9B6CF0), // purple
  ];
}

class AppShadows {
  AppShadows._();

  /// Level 1 - surface cards.
  static const List<BoxShadow> card = [
    BoxShadow(
        color: AppColors.shadowInk4,
        offset: Offset(0, 8),
        blurRadius: 24,
        spreadRadius: -4),
    BoxShadow(
        color: AppColors.shadowInk2,
        offset: Offset(0, 2),
        blurRadius: 6,
        spreadRadius: -1),
  ];

  /// Level 2 - floating bottom navigation capsule.
  static const List<BoxShadow> dock = [
    BoxShadow(
        color: Color(0x142B2420),
        offset: Offset(0, 12),
        blurRadius: 32,
        spreadRadius: -4),
    BoxShadow(
        color: Color(0x0FDE8A46),
        offset: Offset(0, 4),
        blurRadius: 12,
        spreadRadius: -2),
  ];

  /// Amber glow under the primary button.
  static const List<BoxShadow> button = [
    BoxShadow(
        color: AppColors.shadowAmber35,
        offset: Offset(0, 10),
        blurRadius: 24,
        spreadRadius: -4),
  ];
}
