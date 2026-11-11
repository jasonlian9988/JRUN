import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/home_repository.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/viewmodels/home_viewmodel.dart';
import 'package:JRun/views/home/progress_section.dart';

/// A moment in Malaysia time (UTC+8).
DateTime my(int y, int m, int d, [int h = 12, int min = 0]) =>
    DateTime.utc(y, m, d, h, min).subtract(const Duration(hours: 8));

RunningActivity act(DateTime at, double km, int seconds) => RunningActivity(
  id: '${at.microsecondsSinceEpoch}',
  startedAt: at,
  endedAt: at.add(Duration(seconds: seconds)),
  durationSeconds: seconds,
  distanceKm: km,
  route: const [],
  weekId: '',
);

class FakeSource implements HomeSource {
  final controller = StreamController<List<RunningActivity>>();

  @override
  Stream<List<RunningActivity>> watchRecent(
    String uid, {
    required DateTime since,
    int limit = 60,
  }) => controller.stream;
}

// Wednesday 28 Oct 2026, 12:00 Malaysia time.
final _now = my(2026, 10, 28);
final _today = act(my(2026, 10, 28, 8), 5, 1500);
final _earlierToday = act(my(2026, 10, 28, 6), 3, 1000);

/// A run 40 days ago: inside Home's 60-day window, outside both chart periods.
final _old = act(my(2026, 9, 18), 5, 1500);

Widget _app(HomeViewModel vm, {bool disableAnimations = false}) => MaterialApp(
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ChangeNotifierProvider<HomeViewModel>.value(
        value: vm,
        child: const ProgressSection(),
      ),
    ),
  ),
);

/// Creates the ViewModel and delivers [runs] as the first snapshot.
Future<(HomeViewModel, FakeSource)> _vm(
  WidgetTester tester,
  List<RunningActivity> runs,
) async {
  final source = FakeSource();
  addTearDown(source.controller.close);
  final vm = HomeViewModel(uid: 'me', source: source, clock: () => _now)
    ..start();
  addTearDown(vm.dispose);
  source.controller.add(runs);
  await tester.pump();
  return (vm, source);
}

Future<void> _finishFade(WidgetTester tester) async {
  await tester.pump(AppMotion.medium);
  await tester.pump(const Duration(milliseconds: 16));
}

double _areaHeight(WidgetTester tester) =>
    tester.getSize(find.byType(AnimatedSwitcher)).height;

void main() {
  group('the chart area keeps one height', () {
    testWidgets('no runs, no runs in the period, and a chart', (tester) async {
      final (vm, source) = await _vm(tester, const []);
      await tester.pumpWidget(_app(vm));
      expect(find.text('Your chart will appear after your first run.'), findsOne);
      final height = _areaHeight(tester);
      expect(height, 190);

      source.controller.add([_old]);
      await tester.pump();
      await _finishFade(tester);
      expect(find.text('No runs in this period.'), findsOne);
      expect(_areaHeight(tester), height);

      source.controller.add([_today]);
      await tester.pump();
      await _finishFade(tester);
      expect(find.byType(BarChart), findsOne);
      expect(_areaHeight(tester), height);
    });

    testWidgets('and the content below it does not move between states', (
      tester,
    ) async {
      final (vm, source) = await _vm(tester, [_old]);
      await tester.pumpWidget(_app(vm));
      final bottomWithMessage = tester.getBottomLeft(find.byType(AnimatedSwitcher)).dy;

      source.controller.add([_today]);
      await tester.pump();
      await _finishFade(tester);
      expect(tester.getBottomLeft(find.byType(AnimatedSwitcher)).dy, bottomWithMessage);
    });
  });

  group('switching the selection', () {
    testWidgets('a new metric cross-fades from the old chart to the new one', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      expect(find.byType(BarChart), findsOne);
      expect(find.byType(LineChart), findsNothing);

      await tester.tap(find.text('Pace'));
      await tester.pump(); // the new content is built, the old one fades out
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(BarChart), findsOne, reason: 'still fading out');
      expect(find.byType(LineChart), findsOne, reason: 'fading in');

      await _finishFade(tester);
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a new period cross-fades too', (tester) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));

      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(BarChart), findsNWidgets(2));

      await _finishFade(tester);
      expect(find.byType(BarChart), findsOne);
    });

    testWidgets('quick repeated switching ends on the last choice', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));

      for (final label in ['Pace', 'Runs', 'Distance', 'Pace', 'Runs']) {
        await tester.tap(find.text(label));
        await tester.pump(const Duration(milliseconds: 40));
      }
      await _finishFade(tester);
      await _finishFade(tester);
      expect(find.byType(BarChart), findsOne);
      expect(find.byType(LineChart), findsNothing);
      expect(vm.metric.name, 'runs');
      expect(tester.takeException(), isNull);
    });

    testWidgets('with "Remove animations" the switch is instant', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm, disableAnimations: true));

      await tester.tap(find.text('Pace'));
      await tester.pump(); // one frame, no time passes
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsOne);
    });
  });

  group('new data for the same selection', () {
    testWidgets('keeps the same chart, so fl_chart animates it itself', (
      tester,
    ) async {
      final (vm, source) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      final before = tester.element(find.byType(BarChart));

      source.controller.add([_today, _earlierToday]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(BarChart), findsOne, reason: 'no cross-fade');
      expect(tester.element(find.byType(BarChart)), same(before));
    });
  });
}
