import '../domain/achievements.dart';
import '../domain/celebrations.dart';
import '../domain/personal_bests.dart';
import 'format.dart';
import 'home_format.dart' show goalKmText;

/// One decimal, rounded DOWN, so 4.99 km never reads "5.0 / 5 km" while the
/// badge is still locked.
String _floorTenth(double km) {
  final v = km.isFinite && km > 0 ? (km * 10).floorToDouble() / 10 : 0.0;
  return v.toStringAsFixed(1);
}

/// The line under an achievement: "Unlocked", or how far it is.
/// "3 / 10 runs", "7.4 / 10 km best single run", "12.4 / 20 km this week",
/// "Set a weekly goal".
String achievementProgressLabel(Achievement a) {
  if (a.unlocked) return 'Unlocked';
  switch (a.id) {
    case AchievementId.firstRun:
      return 'No runs yet';
    case AchievementId.finisher5k:
    case AchievementId.finisher10k:
      return '${_floorTenth(a.current)} / ${goalKmText(a.target)} km best single run';
    case AchievementId.tenRuns:
      return '${a.current.round()} / ${a.target.round()} runs';
    case AchievementId.weeklyGoal:
      if (a.target <= 0) return 'Set a weekly goal';
      return '${_floorTenth(a.current)} / ${goalKmText(a.target)} km this week';
  }
}

String personalBestTitle(PersonalBestKind kind) => switch (kind) {
      PersonalBestKind.longestDistance => 'Longest distance',
      PersonalBestKind.longestTime => 'Longest time',
      PersonalBestKind.fastest1k => 'Fastest 1 km',
      PersonalBestKind.fastest5k => 'Fastest 5 km',
    };

/// A record value as number and unit: ("12.34", "km"), ("1:05:09", null),
/// ("4:58", "/km"), ("24:10", null).
(String, String?) personalBestValueParts(PersonalBestKind kind, double value) {
  final seconds = value.isFinite ? value.round() : 0;
  return switch (kind) {
    PersonalBestKind.longestDistance =>
      (formatDistanceKm(value.isFinite ? value : 0), 'km'),
    PersonalBestKind.longestTime => (formatDuration(seconds), null),
    PersonalBestKind.fastest1k => (formatSplitPace(seconds), '/km'),
    PersonalBestKind.fastest5k => (formatDuration(seconds), null),
  };
}

/// A record value in one piece: "12.34 km", "1:05:09", "4:58 /km", "24:10".
String personalBestValueText(PersonalBestKind kind, double value) {
  final (number, unit) = personalBestValueParts(kind, value);
  return unit == null ? number : '$number $unit';
}

// Celebration overlay after a save. The eyebrow and the counter are upper
// case on purpose (the student's design for the overlay).

String celebrationEyebrow(Celebration c) => switch (c) {
      AchievementUnlocked() => 'ACHIEVEMENT UNLOCKED',
      RecordBroken() => 'NEW PERSONAL BEST',
    };

String celebrationTitle(Celebration c) => switch (c) {
      AchievementUnlocked(:final achievement) => achievement.title,
      RecordBroken(:final record) => personalBestTitle(record.kind),
    };

/// The line under an unlocked achievement, in the past tense.
String achievementUnlockedLine(AchievementId id) => switch (id) {
      AchievementId.firstRun => 'You saved your first run with JRun.',
      AchievementId.finisher5k => 'You finished a single run of 5 km or more.',
      AchievementId.finisher10k =>
        'You finished a single run of 10 km or more.',
      AchievementId.tenRuns => 'You have saved 10 runs.',
      AchievementId.weeklyGoal => 'You reached your weekly goal this week.',
    };

/// A broken record as ("old", "new"): ("5:02 /km", "4:48 /km"),
/// ("8.20 km", "10.05 km"), ("24:10", "23:41"). The old value is null when
/// there was none (never the case for a broken record today).
(String?, String) recordChangeTexts(BrokenRecord r) {
  final old = r.oldValue;
  return (
    old == null ? null : personalBestValueText(r.kind, old),
    personalBestValueText(r.kind, r.newValue),
  );
}

/// "1 OF 3" above the badge when several things are celebrated.
String celebrationCounter(int index, int count) => '${index + 1} OF $count';
