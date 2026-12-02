import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/personal_bests.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/utils/achievement_format.dart';

/// A valid run at 6:00 per km.
PredictionRun run(double km) =>
    PredictionRun(distanceKm: km, durationSeconds: (km * 360).round());

List<Achievement> calc({
  int runCount = 0,
  List<PredictionRun> runs = const [],
  double weekKm = 0,
  double? goal,
}) =>
    achievementsFor(
        runCount: runCount, runs: runs, weekKm: weekKm, weeklyGoalKm: goal);

Achievement pick(List<Achievement> list, AchievementId id) =>
    list.firstWhere((a) => a.id == id);

void main() {
  test('always the same five, in order', () {
    expect(calc().map((a) => a.id), AchievementId.values);
    expect(calc().map((a) => a.title), [
      'First Run',
      '5K Finisher',
      '10K Finisher',
      '10 Runs',
      'Weekly Goal Reached',
    ]);
  });

  test('zero runs: everything is locked', () {
    final list = calc();
    expect(list.where((a) => a.unlocked), isEmpty);
    expect(achievementProgressLabel(pick(list, AchievementId.firstRun)),
        'No runs yet');
    expect(achievementProgressLabel(pick(list, AchievementId.finisher5k)),
        '0.0 / 5 km best single run');
    expect(achievementProgressLabel(pick(list, AchievementId.tenRuns)),
        '0 / 10 runs');
  });

  test('First Run uses the lifetime counter', () {
    final a = pick(calc(runCount: 1), AchievementId.firstRun);
    expect(a.unlocked, isTrue);
    expect(achievementProgressLabel(a), 'Unlocked');
  });

  test('10 Runs: 9 is locked, 10 is unlocked', () {
    final nine = pick(calc(runCount: 9), AchievementId.tenRuns);
    expect(nine.unlocked, isFalse);
    expect(achievementProgressLabel(nine), '9 / 10 runs');
    expect(nine.fraction, closeTo(0.9, 1e-9));
    expect(pick(calc(runCount: 10), AchievementId.tenRuns).unlocked, isTrue);
  });

  test('5K Finisher: 4.99 km is locked, exactly 5.0 km is unlocked', () {
    final almost = pick(calc(runs: [run(4.99)]), AchievementId.finisher5k);
    expect(almost.unlocked, isFalse);
    expect(achievementProgressLabel(almost), '4.9 / 5 km best single run',
        reason: 'rounded down, never "5.0 / 5" while locked');
    expect(pick(calc(runs: [run(5.0)]), AchievementId.finisher5k).unlocked,
        isTrue);
  });

  test('10K Finisher: 9.99 km is locked, exactly 10.0 km is unlocked', () {
    final almost = pick(calc(runs: [run(9.99)]), AchievementId.finisher10k);
    expect(almost.unlocked, isFalse);
    expect(achievementProgressLabel(almost), '9.9 / 10 km best single run');
    final done = calc(runs: [run(10.0)]);
    expect(pick(done, AchievementId.finisher10k).unlocked, isTrue);
    expect(pick(done, AchievementId.finisher5k).unlocked, isTrue);
  });

  test('a single run counts, not the sum of runs', () {
    final list = calc(runs: [run(3), run(3), run(3)]);
    expect(pick(list, AchievementId.finisher5k).unlocked, isFalse);
    expect(pick(list, AchievementId.finisher5k).current, 3);
  });

  test('a run with an invalid pace does not count for the finishers', () {
    final walk = PredictionRun(distanceKm: 10.5, durationSeconds: 10 * 800);
    expect(pick(calc(runs: [walk]), AchievementId.finisher10k).unlocked,
        isFalse);
  });

  group('Weekly Goal Reached', () {
    test('no goal set: locked with a hint', () {
      final a = pick(calc(weekKm: 50), AchievementId.weeklyGoal);
      expect(a.unlocked, isFalse);
      expect(a.target, 0);
      expect(achievementProgressLabel(a), 'Set a weekly goal');
      expect(a.fraction, 0);
    });

    test('an unusable stored goal counts as no goal', () {
      final a = pick(calc(weekKm: 5, goal: 0), AchievementId.weeklyGoal);
      expect(achievementProgressLabel(a), 'Set a weekly goal');
    });

    test('below the goal: progress; at the goal: unlocked', () {
      final below = pick(calc(weekKm: 12.46, goal: 20), AchievementId.weeklyGoal);
      expect(below.unlocked, isFalse);
      expect(achievementProgressLabel(below), '12.4 / 20 km this week');
      expect(pick(calc(weekKm: 20, goal: 20), AchievementId.weeklyGoal).unlocked,
          isTrue);
      expect(
          pick(calc(weekKm: 19.99, goal: 20), AchievementId.weeklyGoal).unlocked,
          isFalse);
    });
  });

  group('personal best texts', () {
    test('titles and values', () {
      expect(personalBestTitle(PersonalBestKind.fastest5k), 'Fastest 5 km');
      expect(personalBestValueText(PersonalBestKind.longestDistance, 5.27),
          '5.27 km');
      expect(personalBestValueText(PersonalBestKind.longestTime, 3909),
          '1:05:09');
      expect(personalBestValueText(PersonalBestKind.longestTime, 1932),
          '32:12');
      expect(personalBestValueText(PersonalBestKind.fastest1k, 298),
          '4:58 /km');
      expect(personalBestValueText(PersonalBestKind.fastest5k, 1450), '24:10');
      expect(personalBestValueParts(PersonalBestKind.fastest1k, 298),
          ('4:58', '/km'));
    });
  });
}
