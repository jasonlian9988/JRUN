import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:JRun/domain/progress_chart.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/home_repository.dart';
import 'package:JRun/theme/app_colors.dart';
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

/// Tuesday 27 Oct: 4 km at 6:30 per km.
final _tuesday = act(my(2026, 10, 27, 8), 4, 1560);

/// Monday 26 Oct: a 100 m walk at 39:00 per km.
final _walk = act(my(2026, 10, 26, 8), 0.1, 234);

/// Tuesday 27 Oct: a 1 km walk at 13:00 per km.
final _slowWalk = act(my(2026, 10, 27, 8), 1, 780);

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

Future<void> _finishRise(WidgetTester tester) async {
  await tester.pump(AppMotion.long);
  await tester.pump(const Duration(milliseconds: 16));
}

/// The bar heights a bar chart was given: the first chart on screen, or the
/// last one (the chart that is fading in during a switch).
List<double> _barHeights(WidgetTester tester, {bool last = false}) {
  final charts = tester.widgetList<BarChart>(find.byType(BarChart));
  final chart = last ? charts.last : charts.first;
  return [for (final g in chart.data.barGroups) g.barRods.single.toY];
}

double _barWidth(WidgetTester tester) => tester
    .widget<BarChart>(find.byType(BarChart))
    .data
    .barGroups
    .first
    .barRods
    .single
    .width;

LineChartData _line(WidgetTester tester) =>
    tester.widget<LineChart>(find.byType(LineChart)).data;

/// Shows the pace chart of the current period and waits for the cross-fade.
Future<void> _showPace(WidgetTester tester) async {
  await tester.tap(find.text('Pace'));
  await tester.pump();
  await _finishFade(tester);
}

/// Screen rectangles of the pace labels on the y-axis, from top to bottom.
List<Rect> _paceLabelRects(WidgetTester tester) {
  final labels = find.descendant(
    of: find.byType(LineChart),
    matching: find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').contains("'"),
    ),
  );
  Rect onScreen(RenderBox box) =>
      MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);
  return [
    for (final e in labels.evaluate()) onScreen(e.renderObject! as RenderBox),
  ]..sort((a, b) => a.top.compareTo(b.top));
}

/// The labels do not touch, and they are far enough apart for the real font:
/// an 11 px label is about 15 px tall, 17 px at the largest font scale the app
/// allows (1.15). The test font has other sizes, hence the fixed number.
void _expectNoOverlap(List<Rect> rects) {
  for (var i = 0; i + 1 < rects.length; i++) {
    final why = 'label ${i + 1} and label $i: $rects';
    expect(rects[i + 1].top, greaterThanOrEqualTo(rects[i].bottom), reason: why);
    expect(
      rects[i + 1].center.dy - rects[i].center.dy,
      greaterThanOrEqualTo(18),
      reason: why,
    );
  }
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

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

    testWidgets('moves the bars from where they are, not from 0 again', (
      tester,
    ) async {
      final (vm, source) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      await tester.pump();
      await _finishRise(tester);
      expect(_barHeights(tester)[2], 5);

      source.controller.add([_today, _earlierToday]);
      await tester.pump(); // the snapshot arrives after this frame
      expect(_barHeights(tester)[2], 5);
      await tester.pump();
      expect(_barHeights(tester)[2], 8, reason: 'no frame at 0 in between');
    });
  });

  group('the bars of a new chart rise once', () {
    testWidgets('they start at 0 and get their values on the next frame', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      // First frame: every bar at 0, on the axis the chart will keep.
      expect(_barHeights(tester), everyElement(0));
      final chart = tester.widget<BarChart>(find.byType(BarChart));
      expect(chart.data.maxY, 5);
      expect(chart.duration, AppMotion.long);
      expect(chart.curve, AppMotion.curve);

      await tester.pump(); // fl_chart gets the real values and animates
      expect(_barHeights(tester), [0, 0, 5, 0, 0, 0, 0]);
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'rising');

      await _finishRise(tester);
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'done');
      expect(_barHeights(tester), [0, 0, 5, 0, 0, 0, 0]);
    });

    testWidgets('a chart that fades in after a switch rises too', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      await tester.pump();
      await _finishRise(tester);

      await tester.tap(find.text('Month'));
      await tester.pump(); // the 30-day chart is built while the week fades
      expect(find.byType(BarChart), findsNWidgets(2));
      expect(_barHeights(tester), [0, 0, 5, 0, 0, 0, 0], reason: 'old chart');
      expect(_barHeights(tester, last: true), hasLength(30));
      expect(_barHeights(tester, last: true), everyElement(0));

      await tester.pump();
      expect(_barHeights(tester, last: true).last, 5, reason: 'today is last');

      await _finishRise(tester);
      expect(find.byType(BarChart), findsOne);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with "Remove animations" the first frame has the values', (
      tester,
    ) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm, disableAnimations: true));
      expect(_barHeights(tester), [0, 0, 5, 0, 0, 0, 0]);
      expect(
        tester.widget<BarChart>(find.byType(BarChart)).duration,
        Duration.zero,
      );
      await tester.pump();
      expect(_barHeights(tester), [0, 0, 5, 0, 0, 0, 0]);
    });
  });

  group('bar width follows the width of the chart', () {
    testWidgets('phone: 14 px in the week and 5 px in the 30-day chart', (
      tester,
    ) async {
      _phone(tester);
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm));
      expect(_barWidth(tester), 14);

      await tester.tap(find.text('Month'));
      await tester.pump();
      await _finishFade(tester);
      expect(_barWidth(tester), 5);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet: wider bars, still inside their slot', (tester) async {
      final (vm, _) = await _vm(tester, [_today]);
      await tester.pumpWidget(_app(vm)); // 800 px wide
      expect(_barWidth(tester), closeTo(31, 0.5));

      await tester.tap(find.text('Month'));
      await tester.pump();
      await _finishFade(tester);
      expect(_barWidth(tester), closeTo(10.9, 0.1));
      expect(_barWidth(tester), lessThan((800 - 32 - 44) / 30));
    });
  });

  group('pace chart', () {
    testWidgets('one very slow day does not stretch the axis', (tester) async {
      final (vm, _) = await _vm(tester, [_walk, _tuesday, _today]);
      await tester.pumpWidget(_app(vm));
      await _showPace(tester);

      // The axis covers the two running days: 4:30 to 7:00 in 30 s steps.
      final data = _line(tester);
      expect(data.minY, 270);
      expect(data.maxY, 420);
      expect(find.text("7'00\""), findsOne);
      expect(find.text("4'30\""), findsOne);
      final labels = _paceLabelRects(tester);
      expect(labels, hasLength(6));
      _expectNoOverlap(labels);
    });

    testWidgets('the slow day sits on the top edge with a hollow dot, and '
        'its tooltip shows the real pace', (tester) async {
      final (vm, _) = await _vm(tester, [_walk, _tuesday, _today]);
      await tester.pumpWidget(_app(vm));
      await _showPace(tester);

      final data = _line(tester);
      final bar = data.lineBarsData.single;
      expect(bar.spots, const [FlSpot(1, 420), FlSpot(2, 390), FlSpot(3, 300)]);

      final walkDot =
          bar.dotData.getDotPainter(bar.spots[0], 0, bar, 0)
              as FlDotCirclePainter;
      expect(walkDot.color, AppColors.surface);
      expect(walkDot.strokeColor, AppColors.primary);
      expect(walkDot.strokeWidth, greaterThan(0));
      final runDot =
          bar.dotData.getDotPainter(bar.spots[2], 0, bar, 2)
              as FlDotCirclePainter;
      expect(runDot.color, AppColors.primary);
      expect(runDot.strokeWidth, 0);

      final tooltip = data.lineTouchData.touchTooltipData.getTooltipItems;
      expect(
        tooltip([LineBarSpot(bar, 0, bar.spots[0])]).single!.text,
        'Mon 26 Oct\n39\'00" /km',
      );
      expect(
        tooltip([LineBarSpot(bar, 0, bar.spots[2])]).single!.text,
        'Wed 28 Oct\n5\'00" /km',
      );
    });

    testWidgets('only walks: every day is on the axis and the labels still '
        'do not run into each other', (tester) async {
      final (vm, _) = await _vm(tester, [_walk, _slowWalk]);
      await tester.pumpWidget(_app(vm));
      await _showPace(tester);

      // 13:00 and 39:00 per km: 10:00 to 40:00 in 5-minute steps.
      final data = _line(tester);
      expect(data.minY, 600);
      expect(data.maxY, 2400);
      expect(data.lineBarsData.single.spots, const [
        FlSpot(1, 2340),
        FlSpot(2, 780),
      ]);
      expect(find.text("40'00\""), findsOne);
      final labels = _paceLabelRects(tester);
      expect(labels.length, lessThanOrEqualTo(maxPaceAxisIntervals + 1));
      expect(labels.length, greaterThanOrEqualTo(3));
      _expectNoOverlap(labels);
    });

    testWidgets('the labels fit on a phone too', (tester) async {
      _phone(tester);
      final (vm, _) = await _vm(tester, [_walk, _slowWalk]);
      await tester.pumpWidget(_app(vm));
      await _showPace(tester);
      _expectNoOverlap(_paceLabelRects(tester));
      expect(tester.takeException(), isNull);
    });

    testWidgets('has the soft fill of the pace chart on the run detail '
        'screen', (tester) async {
      final (vm, _) = await _vm(tester, [_tuesday, _today]);
      await tester.pumpWidget(_app(vm));
      await _showPace(tester);
      final bar = _line(tester).lineBarsData.single;
      expect(bar.belowBarData.show, isTrue);
      expect(bar.belowBarData.color, AppColors.primaryFill);
    });
  });
}
