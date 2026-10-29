import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/domain/progress_chart.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/home_repository.dart';
import 'package:JRun/viewmodels/home_viewmodel.dart';

DateTime my(int y, int m, int d, [int h = 12, int min = 0]) =>
    DateTime.utc(y, m, d, h, min).subtract(const Duration(hours: 8));

RunningActivity act(DateTime at, double km, int seconds, {bool pending = false}) {
  return RunningActivity(
    id: '${at.microsecondsSinceEpoch}',
    startedAt: at,
    endedAt: at.add(Duration(seconds: seconds)),
    durationSeconds: seconds,
    distanceKm: km,
    route: const [],
    weekId: '',
    isPending: pending,
  );
}

class FakeSource implements HomeSource {
  final controllers = <StreamController<List<RunningActivity>>>[];
  DateTime? lastSince;
  int? lastLimit;

  @override
  Stream<List<RunningActivity>> watchRecent(String uid,
      {required DateTime since, int limit = 60}) {
    lastSince = since;
    lastLimit = limit;
    final c = StreamController<List<RunningActivity>>();
    controllers.add(c);
    return c.stream;
  }

  StreamController<List<RunningActivity>> get current => controllers.last;
}

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  // Wednesday 28 Oct 2026, 12:00 Malaysia time.
  final now = my(2026, 10, 28);
  late FakeSource src;
  HomeViewModel make() => HomeViewModel(uid: 'me', source: src, clock: () => now);

  setUp(() => src = FakeSource());

  test('starts loading, then ready with an empty list', () async {
    final vm = make();
    expect(vm.status, HomeStatus.loading);
    vm.start();
    src.current.add(const []);
    await pump();
    expect(vm.status, HomeStatus.ready);
    expect(vm.weekStats.runCount, 0);
    expect(vm.streak.days, 0);
    expect(vm.recent, isEmpty);
    expect(vm.prediction.status, PredictionStatus.notEnoughData);
    expect(vm.weekDaily, List<double>.filled(7, 0));
  });

  test('asks for the last $homeWindowDays days, with a limit', () {
    final vm = make()..start();
    expect(src.lastLimit, homeRunLimit);
    expect(now.difference(src.lastSince!).inDays, homeWindowDays);
    vm.dispose();
  });

  test('computes week stats, streak, strip, recent runs', () async {
    final vm = make()..start();
    src.current.add([
      act(my(2026, 10, 28, 6), 6.2, 2050), // Wed
      act(my(2026, 10, 27, 6), 4.0, 1300), // Tue
      act(my(2026, 10, 26, 18), 4.2, 1300), // Mon
      act(my(2026, 10, 24, 7), 8.0, 2900), // last Saturday
    ]);
    await pump();

    expect(vm.weekStats.runCount, 3);
    expect(vm.weekStats.totalKm, closeTo(14.4, 1e-9));
    expect(vm.streak.days, 3);
    expect(vm.streak.ranToday, isTrue);
    expect(vm.todayIndex, 2);
    expect(vm.weekDaily[0], closeTo(4.2, 1e-9));
    expect(vm.weekDaily[2], closeTo(6.2, 1e-9));
    expect(vm.recent.length, recentRunsShown);
    expect(vm.recent.first.distanceKm, 6.2); // newest first
    expect(vm.week.id, '2026-W44');
  });

  test('recent runs are sorted newest first even if the stream is not', () async {
    final vm = make()..start();
    src.current.add([
      act(my(2026, 10, 20), 1, 400),
      act(my(2026, 10, 27), 2, 700),
      act(my(2026, 10, 25), 3, 1000),
      act(my(2026, 10, 22), 4, 1300),
    ]);
    await pump();
    expect(vm.recent.map((a) => a.distanceKm), [2, 3, 4]);
  });

  test('one 4 km run gives a general estimate', () async {
    final vm = make()..start();
    src.current.add([act(my(2026, 10, 28, 6), 4.0, 1400)]);
    await pump();
    expect(vm.prediction.status, PredictionStatus.general);
    expect(vm.prediction.predictions.length, 2);
  });

  test('five valid runs give a personal estimate', () async {
    final vm = make()..start();
    src.current.add([
      act(my(2026, 10, 28, 6), 3, 900),
      act(my(2026, 10, 27, 6), 4, 1250),
      act(my(2026, 10, 25, 6), 2, 650),
      act(my(2026, 10, 24, 6), 5, 1600),
      act(my(2026, 10, 22, 6), 6, 1950),
    ]);
    await pump();
    expect(vm.prediction.status, PredictionStatus.personal);
    expect(vm.prediction.validRunCount, 5);
  });

  test('a new emission replaces the data (a run was just saved)', () async {
    final vm = make()..start();
    src.current.add(const []);
    await pump();
    expect(vm.weekStats.runCount, 0);

    src.current.add([act(my(2026, 10, 28, 7), 5, 1500, pending: true)]);
    await pump();
    expect(vm.weekStats.runCount, 1);
    expect(vm.recent.single.isPending, isTrue);
  });

  test('stream error: error status; start() again recovers', () async {
    final vm = make()..start();
    src.current.addError(Exception('permission-denied'));
    await pump();
    expect(vm.status, HomeStatus.error);

    vm.start();
    expect(src.controllers.length, 2);
    src.current.add([act(my(2026, 10, 28, 7), 5, 1500)]);
    await pump();
    expect(vm.status, HomeStatus.ready);
    expect(vm.weekStats.runCount, 1);
  });

  test('refreshClock re-evaluates the week when the day changed', () async {
    var t = now;
    final vm = HomeViewModel(uid: 'me', source: src, clock: () => t)..start();
    src.current.add([act(my(2026, 10, 28, 7), 5, 1500)]);
    await pump();
    expect(vm.weekStats.runCount, 1);

    t = my(2026, 11, 2, 9); // next Monday
    vm.refreshClock();
    expect(vm.week.id, '2026-W45');
    expect(vm.weekStats.runCount, 0);
    expect(vm.streak.days, 0);
  });

  test('events after dispose are ignored', () async {
    final vm = make()..start();
    final c = src.current;
    vm.dispose();
    expect(() => c.add(const []), returnsNormally);
    await pump();
  });

  group('progress chart state', () {
    test('defaults to the week and distance', () {
      final vm = make();
      expect(vm.period, ProgressPeriod.week);
      expect(vm.metric, ProgressMetric.distance);
      expect(vm.progress.buckets.length, 7);
      expect(vm.hasRuns, isFalse);
    });

    test('switching the period rebuilds the buckets', () async {
      final vm = make()..start();
      src.current.add([
        act(my(2026, 10, 28, 6), 5, 1500),
        act(my(2026, 10, 10, 6), 8, 2700), // outside this week, inside 30 days
      ]);
      await pump();
      expect(vm.hasRuns, isTrue);
      expect(vm.progress.totalRuns, 1);

      vm.selectPeriod(ProgressPeriod.month);
      expect(vm.progress.buckets.length, monthWindowDays);
      expect(vm.progress.totalRuns, 2);

      vm.selectPeriod(ProgressPeriod.week);
      expect(vm.progress.totalRuns, 1);
    });

    test('switching the metric notifies without touching the data', () async {
      final vm = make()..start();
      src.current.add([act(my(2026, 10, 28, 6), 5, 1500)]);
      await pump();
      var calls = 0;
      vm.addListener(() => calls++);
      vm.selectMetric(ProgressMetric.pace);
      expect(vm.metric, ProgressMetric.pace);
      expect(calls, 1);
      vm.selectMetric(ProgressMetric.pace); // same value: no notification
      expect(calls, 1);
    });
  });
}
