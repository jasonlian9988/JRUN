/// The five achievements, derived in memory (pure Dart). Nothing is stored.
///
/// Inputs: the lifetime run counter of the profile (all runs ever), the
/// runner's saved runs that the app has loaded (the newest 200, see
/// AchievementsViewModel), this week's distance and the weekly goal.
library;

import 'prediction.dart' show PredictionRun, isValidRun;
import 'weekly_goal.dart' show goalProgress, isUsableWeeklyGoal;

enum AchievementId {
  firstRun,
  finisher5k,
  finisher10k,
  tenRuns,

  /// This week's distance reached the weekly goal. It is about the CURRENT
  /// week, so it locks again every Monday (agreed with the student, 23 Nov).
  weeklyGoal,
}

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.unlocked,
    required this.current,
    required this.target,
  });

  final AchievementId id;
  final String title;
  final String description;
  final bool unlocked;

  /// Progress towards [target], in the unit of the achievement (runs or
  /// km). For the weekly goal without a goal both are 0.
  final double current;
  final double target;

  /// 0..1 for a progress bar.
  double get fraction {
    if (unlocked) return 1;
    if (!target.isFinite || target <= 0 || !current.isFinite) return 0;
    return (current / target).clamp(0.0, 1.0).toDouble();
  }
}

/// The single runs a finisher badge needs.
const double finisher5kKm = 5.0;
const double finisher10kKm = 10.0;

/// Runs for the "10 Runs" badge.
const int tenRunsTarget = 10;

/// The longest valid single run of [runs] in km (0 without one). Validity is
/// the prediction's rule (`isValidRun`), so a walk does not count.
double longestValidRunKm(Iterable<PredictionRun> runs) {
  var best = 0.0;
  for (final r in runs) {
    if (isValidRun(r) && r.distanceKm > best) best = r.distanceKm;
  }
  return best;
}

/// The five achievements, always in the same order.
///
/// [runCount] is the profile's lifetime counter. [runs] are the loaded runs;
/// the finisher badges can only see those. [weekKm] is this week's distance
/// and [weeklyGoalKm] the goal (null or unusable = no goal set).
List<Achievement> achievementsFor({
  required int runCount,
  required Iterable<PredictionRun> runs,
  required double weekKm,
  required double? weeklyGoalKm,
}) {
  final count = runCount < 0 ? 0 : runCount;
  final longest = longestValidRunKm(runs);
  final goal = weeklyGoalKm;
  final hasGoal = goal != null && isUsableWeeklyGoal(goal);
  final week = weekKm.isFinite && weekKm > 0 ? weekKm : 0.0;

  return [
    Achievement(
      id: AchievementId.firstRun,
      title: 'First Run',
      description: 'Save your first run.',
      unlocked: count >= 1,
      current: count >= 1 ? 1 : 0,
      target: 1,
    ),
    Achievement(
      id: AchievementId.finisher5k,
      title: '5K Finisher',
      description: 'Finish a single run of 5 km or more.',
      unlocked: longest >= finisher5kKm,
      current: longest,
      target: finisher5kKm,
    ),
    Achievement(
      id: AchievementId.finisher10k,
      title: '10K Finisher',
      description: 'Finish a single run of 10 km or more.',
      unlocked: longest >= finisher10kKm,
      current: longest,
      target: finisher10kKm,
    ),
    Achievement(
      id: AchievementId.tenRuns,
      title: '10 Runs',
      description: 'Save 10 runs.',
      unlocked: count >= tenRunsTarget,
      current: count.toDouble(),
      target: tenRunsTarget.toDouble(),
    ),
    Achievement(
      id: AchievementId.weeklyGoal,
      title: 'Weekly Goal Reached',
      description: 'Run your weekly goal distance this week '
          '(Monday to Sunday). It starts again every Monday.',
      unlocked: hasGoal && goalProgress(week, goal).reached,
      current: hasGoal ? week : 0,
      target: hasGoal ? goal : 0,
    ),
  ];
}
