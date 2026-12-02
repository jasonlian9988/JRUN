import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/celebrations.dart';
import 'package:JRun/domain/personal_bests.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/models/user_profile.dart';
import 'package:JRun/viewmodels/achievements_viewmodel.dart';
import 'package:JRun/viewmodels/profile_store.dart';

/// A moment in Malaysia time (UTC+8).
DateTime my(int y, int m, int d, [int h = 8]) =>
    DateTime.utc(y, m, d, h).subtract(const Duration(hours: 8));

/// Wednesday 18 Nov 2026, noon in Malaysia (week 16 - 22 Nov).
final _now = my(2026, 11, 18, 12);

RunningActivity act(
  String id,
  DateTime at,
  double km, {
  int? seconds,
  List<int> splits = const [],
  int gap = 0,
}) {
  final s = seconds ?? (km * 360).round();
  return RunningActivity(
    id: id,
    startedAt: at,
    endedAt: at.add(Duration(seconds: s)),
    durationSeconds: s,
    distanceKm: km,
    route: const [],
    weekId: '',
    splitSeconds: splits,
    maxGapSeconds: gap,
  );
}

class _Source {
  // Broadcast: "Try again" listens a second time, like a new Firestore query.
  final controller = StreamController<List<RunningActivity>>.broadcast();
  String? uid;
  int? limit;
  int calls = 0;

  Stream<List<RunningActivity>> watch(String uid, {int limit = 30}) {
    calls++;
    this.uid = uid;
    this.limit = limit;
    return controller.stream;
  }
}

(AchievementsViewModel, _Source, ProfileStore) make({
  int runCount = 0,
  double? goal,
}) {
  final store = ProfileStore(UserProfile(
    uid: 'me',
    displayName: 'Me',
    runCount: runCount,
    weeklyGoalKm: goal,
  ));
  final source = _Source();
  final vm = AchievementsViewModel(
      store: store, watch: source.watch, clock: () => _now)
    ..start();
  addTearDown(() {
    vm.dispose();
    source.controller.close();
  });
  return (vm, source, store);
}

Achievement pick(AchievementsViewModel vm, AchievementId id) =>
    vm.achievements.firstWhere((a) => a.id == id);

void main() {
  test('reads the newest 200 runs of the signed-in runner, once', () {
    final (vm, source, _) = make();
    expect(vm.state, AchievementsState.loading);
    expect(source.uid, 'me');
    expect(source.limit, achievementsRunLimit);
    expect(achievementsRunLimit, 200);
    vm.start();
    expect(source.calls, 1, reason: 'start twice still listens once');
  });

  test('derives achievements and records from the runs and the profile',
      () async {
    final (vm, source, _) = make(runCount: 3, goal: 10);
    source.controller.add([
      act('this-week', my(2026, 11, 17), 6.0,
          splits: [350, 345, 340, 335, 330, 400]),
      act('last-week', my(2026, 11, 12), 4.0),
      act('walk', my(2026, 11, 16), 12.0, seconds: 12 * 800),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(vm.state, AchievementsState.ready);
    expect(vm.loadedRunCount, 3);
    expect(pick(vm, AchievementId.firstRun).unlocked, isTrue);
    expect(pick(vm, AchievementId.finisher5k).unlocked, isTrue);
    expect(pick(vm, AchievementId.finisher10k).unlocked, isFalse,
        reason: 'the 12 km walk is not a valid run');
    expect(pick(vm, AchievementId.tenRuns).current, 3);

    // This week (16 - 22 Nov): 6.0 + the 12 km walk = 18 km >= 10 km goal.
    expect(pick(vm, AchievementId.weeklyGoal).unlocked, isTrue);
    expect(pick(vm, AchievementId.weeklyGoal).current, closeTo(18, 1e-9));
    expect(vm.unlockedCount, 3);

    final pb = vm.personalBests;
    expect(pb[PersonalBestKind.longestDistance]!.activityId, 'this-week');
    expect(pb[PersonalBestKind.fastest1k]!.value, 330);
    expect(pb[PersonalBestKind.fastest5k]!.value, 1700);
  });

  test('a profile change (new run counter, new goal) recomputes', () async {
    final (vm, source, store) = make(runCount: 9);
    source.controller.add([act('a', my(2026, 11, 17), 3)]);
    await Future<void>.delayed(Duration.zero);
    expect(pick(vm, AchievementId.tenRuns).unlocked, isFalse);
    expect(pick(vm, AchievementId.weeklyGoal).target, 0, reason: 'no goal');

    var notified = 0;
    vm.addListener(() => notified++);
    store.addRun(3);
    expect(pick(vm, AchievementId.tenRuns).unlocked, isTrue);
    expect(notified, 1);

    store.update(UserProfile(
        uid: 'me', displayName: 'Me', runCount: 10, weeklyGoalKm: 2));
    expect(pick(vm, AchievementId.weeklyGoal).unlocked, isTrue);
  });

  test('a failed first load shows the error; "Try again" listens again',
      () async {
    final (vm, source, _) = make();
    source.controller.addError(Exception('offline'));
    await Future<void>.delayed(Duration.zero);
    expect(vm.state, AchievementsState.error);

    vm.retry();
    expect(vm.state, AchievementsState.loading);
    expect(source.calls, 2);
  });

  test('an error after the data is loaded keeps the data', () async {
    final (vm, source, _) = make(runCount: 1);
    source.controller.add([act('a', my(2026, 11, 17), 5)]);
    await Future<void>.delayed(Duration.zero);
    source.controller.addError(Exception('offline'));
    await Future<void>.delayed(Duration.zero);
    expect(vm.state, AchievementsState.ready);
    expect(pick(vm, AchievementId.finisher5k).unlocked, isTrue);
  });

  group('saveWithCelebrations', () {
    // The run being saved: 5.3 km at 5:40 /km, this week.
    final saved = act('saved-1', my(2026, 11, 18, 7), 5.3,
        seconds: 1802, splits: [340, 340, 340, 340, 340]);

    /// A save that answers with [result] and counts its calls.
    (Future<RunningActivity?> Function(), List<int>) saver(
        RunningActivity? result) {
      final calls = [0];
      return (
        () async {
          calls[0]++;
          return result;
        },
        calls,
      );
    }

    Future<AchievementsViewModel> loaded() async {
      final (vm, source, _) = make(runCount: 2, goal: 20);
      source.controller.add([
        act('a', my(2026, 11, 12), 4.0,
            seconds: 1500, splits: [375, 375, 375, 375]),
        act('b', my(2026, 11, 10), 3.0),
      ]);
      await Future<void>.delayed(Duration.zero);
      return vm;
    }

    test('a successful save returns the run and what it newly earned', () async {
      final vm = await loaded();
      final (save, calls) = saver(saved);
      final result = await vm.saveWithCelebrations(save);

      expect(calls[0], 1);
      expect(result.activity, same(saved));
      expect(
        [
          for (final c in result.celebrations)
            if (c is AchievementUnlocked) c.achievement.id,
        ],
        [AchievementId.finisher5k],
      );
      expect(
        [
          for (final c in result.celebrations)
            if (c is RecordBroken) c.record.kind,
        ],
        [
          PersonalBestKind.longestDistance,
          PersonalBestKind.longestTime,
          PersonalBestKind.fastest1k,
        ],
      );
    });

    test('a failed save celebrates nothing', () async {
      final vm = await loaded();
      final (save, calls) = saver(null);
      final result = await vm.saveWithCelebrations(save);
      expect(calls[0], 1);
      expect(result.activity, isNull);
      expect(result.celebrations, isEmpty);
    });

    test('before the runs are loaded the run is saved but nothing is celebrated',
        () async {
      final (vm, _, _) = make(runCount: 0);
      expect(vm.celebrationBase, isNull);
      final (save, calls) = saver(saved);
      final result = await vm.saveWithCelebrations(save);
      expect(calls[0], 1);
      expect(result.activity, same(saved));
      expect(result.celebrations, isEmpty);
    });

    test('a failed save and a successful retry celebrate once', () async {
      final vm = await loaded();
      final (failing, _) = saver(null);
      final (working, _) = saver(saved);
      final first = await vm.saveWithCelebrations(failing);
      final second = await vm.saveWithCelebrations(working);
      expect(first.celebrations, isEmpty);
      expect(second.celebrations, isNotEmpty);
    });

    test('the "before" is read before the save starts', () async {
      final (vm, source, store) = make(runCount: 9);
      source.controller.add([act('a', my(2026, 11, 12), 3.0)]);
      await Future<void>.delayed(Duration.zero);
      // A save that already raises the profile counter while it runs (as
      // ProfileStore.addRun would): the comparison must still start from 9.
      final result = await vm.saveWithCelebrations(() async {
        store.addRun(saved.distanceKm);
        return saved;
      });
      expect(
        [
          for (final c in result.celebrations)
            if (c is AchievementUnlocked) c.achievement.id,
        ],
        contains(AchievementId.tenRuns),
      );
    });
  });
}
