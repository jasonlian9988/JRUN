import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/celebrations.dart';
import 'package:JRun/domain/personal_bests.dart';
import 'package:JRun/utils/achievement_format.dart';

/// A moment in Malaysia time (UTC+8).
DateTime my(int y, int m, int d, [int h = 8]) =>
    DateTime.utc(y, m, d, h).subtract(const Duration(hours: 8));

/// Wednesday 18 Nov 2026, noon in Malaysia (week 16 - 22 Nov).
final _now = my(2026, 11, 18, 12);

/// A run at 6:00 /km unless [seconds] is given; splits of 360 s per full km
/// unless [splits] is given.
RecordRun run(
  String id,
  DateTime at,
  double km, {
  int? seconds,
  List<int>? splits,
  int gap = 0,
}) =>
    RecordRun(
      id: id,
      startedAt: at,
      distanceKm: km,
      durationSeconds: seconds ?? (km * 360).round(),
      splitSeconds: splits ?? List.filled(km.floor(), 360),
      maxGapSeconds: gap,
    );

ProgressInputs inputs(
  List<RecordRun> runs, {
  int? runCount,
  double? goal,
}) =>
    ProgressInputs(
      runCount: runCount ?? runs.length,
      runs: runs,
      weeklyGoalKm: goal,
    );

List<Celebration> celebrate(
  ProgressInputs before,
  RecordRun saved, {
  DateTime? now,
}) =>
    celebrationsForSavedRun(before: before, saved: saved, now: now ?? _now);

List<AchievementId> unlockedIds(List<Celebration> cs) => [
      for (final c in cs)
        if (c is AchievementUnlocked) c.achievement.id,
    ];

List<PersonalBestKind> brokenKinds(List<Celebration> cs) => [
      for (final c in cs)
        if (c is RecordBroken) c.record.kind,
    ];

void main() {
  final lastWeek = my(2026, 11, 10);
  final monday = my(2026, 11, 16);

  group('celebrationsForSavedRun', () {
    test('an ordinary run that beats nothing celebrates nothing', () {
      final before = inputs([
        run('a', lastWeek, 6.0, seconds: 1800, splits: [290, 295, 300, 300, 305, 310]),
        run('b', my(2026, 11, 11), 3.0),
      ]);
      // Shorter, slower and shorter in time than the records above.
      final saved = run('new', monday, 3.0, seconds: 1200, splits: [400, 400, 400]);
      expect(celebrate(before, saved), isEmpty);
    });

    test('the very first run unlocks First Run only: its records are a baseline',
        () {
      final cs = celebrate(inputs(const []), run('new', monday, 3.0));
      expect(unlockedIds(cs), [AchievementId.firstRun]);
      expect(brokenKinds(cs), isEmpty);
    });

    test('one run can unlock and break several things at once, in a fixed order',
        () {
      // Nine earlier runs, the longest 4.9 km.
      final earlier = [
        for (var i = 0; i < 8; i++) run('r$i', my(2026, 11, 1 + i), 3.0),
        run('long', my(2026, 11, 9), 4.9, seconds: 1800, splits: [360, 360, 360, 360]),
      ];
      // 10.2 km, faster per km than anything before.
      final saved = run('new', monday, 10.2,
          seconds: 3400, splits: List.filled(10, 330));
      final cs = celebrate(inputs(earlier, goal: 10), saved);

      expect(unlockedIds(cs), [
        AchievementId.finisher5k,
        AchievementId.finisher10k,
        AchievementId.tenRuns,
        AchievementId.weeklyGoal,
      ]);
      // Fastest 5 km did not exist before (no run had 5 splits): baseline.
      expect(brokenKinds(cs), [
        PersonalBestKind.longestDistance,
        PersonalBestKind.longestTime,
        PersonalBestKind.fastest1k,
      ]);
      // Achievements first, then records.
      expect(cs.first, isA<AchievementUnlocked>());
      expect(cs.last, isA<RecordBroken>());
      final distance = cs.whereType<RecordBroken>().first.record;
      expect(distance.oldValue, 4.9);
      expect(distance.newValue, 10.2);
      expect(distance.activityId, 'new');
    });

    test('an achievement that was already unlocked is not celebrated again', () {
      final before = inputs([run('a', lastWeek, 5.5)], runCount: 12);
      final cs = celebrate(before, run('new', monday, 5.2, seconds: 2100));
      expect(unlockedIds(cs), isEmpty);
    });

    test('9 -> 10 runs unlocks 10 Runs; 10 -> 11 does not', () {
      expect(
        unlockedIds(celebrate(inputs(const [], runCount: 9), run('n', monday, 2))),
        [AchievementId.tenRuns],
      );
      expect(
        unlockedIds(celebrate(inputs(const [], runCount: 10), run('n', monday, 2))),
        isEmpty,
      );
    });

    test('crossing the weekly goal celebrates it; without a goal it never does',
        () {
      final thisWeek = [run('a', monday, 8.0, seconds: 2880, splits: List.filled(8, 360))];
      final saved = run('new', my(2026, 11, 17), 2.0);
      expect(unlockedIds(celebrate(inputs(thisWeek, goal: 10), saved)),
          [AchievementId.weeklyGoal]);
      expect(unlockedIds(celebrate(inputs(thisWeek, goal: 11), saved)), isEmpty);
      expect(unlockedIds(celebrate(inputs(thisWeek), saved)), isEmpty);
    });

    test('a goal already reached this week is not celebrated again', () {
      final thisWeek = [run('a', monday, 10.5, seconds: 3780, splits: List.filled(10, 360))];
      final cs = celebrate(inputs(thisWeek, goal: 10), run('new', my(2026, 11, 17), 2));
      expect(unlockedIds(cs), isEmpty);
    });

    test('an equal record is not broken', () {
      final before = inputs([
        run('a', lastWeek, 5.0, seconds: 1800, splits: [360, 360, 360, 360, 360]),
      ]);
      final cs = celebrate(before,
          run('new', monday, 5.0, seconds: 1800, splits: [360, 360, 360, 360, 360]));
      expect(brokenKinds(cs), isEmpty);
    });

    test('a run with an invalid pace breaks no record and unlocks no finisher',
        () {
      final before = inputs([run('a', lastWeek, 3.0)]);
      // 6 km in 2 hours = 20:00 /km: outside the valid window.
      final walk = run('new', monday, 6.0, seconds: 7200, splits: List.filled(6, 1200));
      final cs = celebrate(before, walk);
      expect(unlockedIds(cs), isEmpty);
      expect(brokenKinds(cs), isEmpty);
    });

    test('a run with a GPS gap over 60 s breaks no record', () {
      final before = inputs([run('a', lastWeek, 3.0)]);
      final cs = celebrate(before,
          run('new', monday, 4.0, seconds: 1200, splits: [300, 300, 300, 300], gap: 61));
      expect(brokenKinds(cs), isEmpty);
    });

    test('the saved run is not counted twice when the stream already had it',
        () {
      final saved = run('new', monday, 5.1, seconds: 1800);
      // The "before" read already contains the run itself.
      final before = inputs([run('a', lastWeek, 3.0), saved], runCount: 1);
      final cs = celebrate(before, saved);
      expect(unlockedIds(cs), contains(AchievementId.finisher5k));
      expect(brokenKinds(cs), contains(PersonalBestKind.longestDistance));
    });
  });

  group('celebration texts', () {
    test('eyebrow, title, line and counter', () {
      final a = achievementsFor(
        runCount: 1,
        runs: const [],
        weekKm: 0,
        weeklyGoalKm: null,
      ).first;
      final unlocked = AchievementUnlocked(a);
      expect(celebrationEyebrow(unlocked), 'ACHIEVEMENT UNLOCKED');
      expect(celebrationTitle(unlocked), 'First Run');
      expect(achievementUnlockedLine(AchievementId.finisher5k),
          'You finished a single run of 5 km or more.');
      expect(celebrationCounter(0, 3), '1 OF 3');
      expect(celebrationCounter(2, 3), '3 OF 3');
    });

    test('a broken record reads old -> new in its own unit', () {
      const pace = RecordBroken(BrokenRecord(
          kind: PersonalBestKind.fastest1k,
          oldValue: 302,
          newValue: 288,
          activityId: 'x'));
      expect(celebrationEyebrow(pace), 'NEW PERSONAL BEST');
      expect(celebrationTitle(pace), 'Fastest 1 km');
      expect(recordChangeTexts(pace.record), ('5:02 /km', '4:48 /km'));

      expect(
        recordChangeTexts(const BrokenRecord(
            kind: PersonalBestKind.longestDistance,
            oldValue: 8.2,
            newValue: 10.05,
            activityId: 'x')),
        ('8.20 km', '10.05 km'),
      );
      expect(
        recordChangeTexts(const BrokenRecord(
            kind: PersonalBestKind.fastest5k,
            oldValue: 1450,
            newValue: 1421,
            activityId: 'x')),
        ('24:10', '23:41'),
      );
      expect(
        recordChangeTexts(const BrokenRecord(
            kind: PersonalBestKind.longestTime,
            oldValue: null,
            newValue: 3909,
            activityId: 'x')).$1,
        isNull,
      );
    });
  });
}
