import 'package:flutter/material.dart';
import '../../domain/achievements.dart';
import '../../domain/personal_bests.dart';
import '../../theme/app_colors.dart';

/// Medal images (assets/medals/, transparent PNG).
const Map<AchievementId, String> achievementMedalAssets = {
  AchievementId.firstRun: 'assets/medals/ach_first_run.png',
  AchievementId.finisher5k: 'assets/medals/ach_5k.png',
  AchievementId.finisher10k: 'assets/medals/ach_10k.png',
  AchievementId.tenRuns: 'assets/medals/ach_10runs.png',
  AchievementId.weeklyGoal: 'assets/medals/ach_weekly_goal.png',
};

const Map<PersonalBestKind, String> personalBestMedalAssets = {
  PersonalBestKind.longestDistance: 'assets/medals/pb_longest_distance.png',
  PersonalBestKind.longestTime: 'assets/medals/pb_longest_time.png',
  PersonalBestKind.fastest1k: 'assets/medals/pb_fastest_1k.png',
  PersonalBestKind.fastest5k: 'assets/medals/pb_fastest_5k.png',
};

/// Shown when a medal image cannot be loaded.
const Map<AchievementId, IconData> achievementFallbackIcons = {
  AchievementId.firstRun: Icons.flag_outlined,
  AchievementId.finisher5k: Icons.directions_run,
  AchievementId.finisher10k: Icons.emoji_events_outlined,
  AchievementId.tenRuns: Icons.repeat,
  AchievementId.weeklyGoal: Icons.event_available_outlined,
};

const Map<PersonalBestKind, IconData> personalBestFallbackIcons = {
  PersonalBestKind.longestDistance: Icons.straighten,
  PersonalBestKind.longestTime: Icons.timer_outlined,
  PersonalBestKind.fastest1k: Icons.bolt,
  PersonalBestKind.fastest5k: Icons.speed,
};

/// Luminance weights (Rec. 709): the image in shades of grey.
const ColorFilter _greyscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0, //
]);

/// A medal. Locked = the same image in grey and faded. A missing or broken
/// image shows [fallbackIcon] instead, never an error. Decorative: the card
/// around it carries the text for screen readers.
class MedalImage extends StatelessWidget {
  const MedalImage({
    super.key,
    required this.asset,
    required this.fallbackIcon,
    this.size = 64,
    this.locked = false,
  });

  final String asset;
  final IconData fallbackIcon;
  final double size;
  final bool locked;

  /// Opacity of a locked medal.
  static const double lockedOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget image = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      // Decode at the size it is drawn, not at 384-500 px.
      cacheWidth: (size * dpr).round(),
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Icon(fallbackIcon,
              size: size * 0.6, color: AppColors.primaryDark),
        ),
      ),
    );
    if (locked) {
      image = Opacity(
        opacity: lockedOpacity,
        child: ColorFiltered(colorFilter: _greyscale, child: image),
      );
    }
    return ExcludeSemantics(child: image);
  }
}
