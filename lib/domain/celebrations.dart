/// What a newly saved run unlocked or broke, derived in memory (pure Dart).
///
/// Nothing is stored. The achievements and records are computed twice from
/// the same inputs, once without the saved run and once with it (and the
/// run counter one higher, as ProfileStore.addRun does after a save), at the
/// same moment. The difference is what the run earned.
library;

import 'achievements.dart';
import 'home_stats.dart' show RunSummary, weekStatsFor;
import 'personal_bests.dart';
import 'prediction.dart' show PredictionRun;

/// Everything the achievements and personal bests are computed from.
class ProgressInputs {
  const ProgressInputs({
    required this.runCount,
    required this.runs,
    required this.weeklyGoalKm,
  });

  /// The profile's lifetime run counter.
  final int runCount;

  /// The loaded runs (the newest 200, see AchievementsViewModel).
  final List<RecordRun> runs;

  /// The weekly goal, null when none is set.
  final double? weeklyGoalKm;
}

/// The achievements and records at one moment.
class ProgressSnapshot {
  const ProgressSnapshot({required this.achievements, required this.bests});

  final List<Achievement> achievements;
  final PersonalBests bests;
}

/// The five achievements and four records of [inputs]. [now] decides which
/// week "this week" is (Monday to Sunday, Malaysia time).
ProgressSnapshot progressFor(ProgressInputs inputs, DateTime now) {
  final weekKm = weekStatsFor([
    for (final r in inputs.runs)
      RunSummary(
        startedAt: r.startedAt,
        distanceKm: r.distanceKm,
        durationSeconds: r.durationSeconds,
      ),
  ], now)
      .totalKm;
  return ProgressSnapshot(
    achievements: achievementsFor(
      runCount: inputs.runCount,
      runs: [
        for (final r in inputs.runs)
          PredictionRun(
              distanceKm: r.distanceKm, durationSeconds: r.durationSeconds),
      ],
      weekKm: weekKm,
      weeklyGoalKm: inputs.weeklyGoalKm,
    ),
    bests: personalBestsFor(inputs.runs),
  );
}

/// One thing to celebrate.
sealed class Celebration {
  const Celebration();
}

/// An achievement that was locked before and is unlocked now.
class AchievementUnlocked extends Celebration {
  const AchievementUnlocked(this.achievement);

  final Achievement achievement;
}

/// A personal best beaten by the new run.
class RecordBroken extends Celebration {
  const RecordBroken(this.record);

  final BrokenRecord record;
}

/// What [after] has that [before] did not: newly unlocked achievements first
/// (in [AchievementId] order), then broken records (in [PersonalBestKind]
/// order). An achievement that was already unlocked is never celebrated
/// again, and a record without a previous value is a baseline, not broken
/// (see [brokenRecords]).
List<Celebration> celebrationsBetween(
  ProgressSnapshot before,
  ProgressSnapshot after,
) {
  final wasUnlocked = {
    for (final a in before.achievements)
      if (a.unlocked) a.id,
  };
  return [
    for (final a in after.achievements)
      if (a.unlocked && !wasUnlocked.contains(a.id)) AchievementUnlocked(a),
    for (final r in brokenRecords(before.bests, after.bests)) RecordBroken(r),
  ];
}

/// What [saved], a run that has just been saved, unlocked or broke.
///
/// [before] are the inputs read BEFORE the save. A run in them with the id of
/// [saved] is left out, so the run is never counted twice even if the
/// activity stream already delivered it.
List<Celebration> celebrationsForSavedRun({
  required ProgressInputs before,
  required RecordRun saved,
  required DateTime now,
}) {
  final others = [
    for (final r in before.runs)
      if (saved.id.isEmpty || r.id != saved.id) r,
  ];
  final withoutRun = ProgressInputs(
    runCount: before.runCount,
    runs: others,
    weeklyGoalKm: before.weeklyGoalKm,
  );
  final withRun = ProgressInputs(
    runCount: before.runCount + 1,
    runs: [saved, ...others],
    weeklyGoalKm: before.weeklyGoalKm,
  );
  return celebrationsBetween(
    progressFor(withoutRun, now),
    progressFor(withRun, now),
  );
}
