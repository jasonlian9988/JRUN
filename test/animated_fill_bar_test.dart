import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/theme/app_colors.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/widgets/animated_fill_bar.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(body: Center(child: SizedBox(width: 200, child: child))),
);

Widget _bar(double fraction, {Color color = AppColors.primary}) =>
    AnimatedFillBar(fraction: fraction, color: color);

/// How much of the track the fill covers right now.
double _fill(WidgetTester tester) =>
    tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox)).widthFactor!;

/// Lets a running animation finish. A controller is only done when more than
/// its duration has passed, so pumping exactly the duration is one frame short.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(AppMotion.long);
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  group('AnimatedFillBar', () {
    testWidgets('it grows from 0 the first time it is built', (tester) async {
      await tester.pumpWidget(_app(_bar(0.6)));
      expect(_fill(tester), 0);

      await tester.pump(const Duration(milliseconds: 150));
      final mid = _fill(tester);
      expect(mid, greaterThan(0));
      expect(mid, lessThan(0.6));

      await _finish(tester);
      expect(_fill(tester), closeTo(0.6, 1e-9));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a new value moves from the old one, not from 0', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_bar(0.4)));
      await _finish(tester);
      await tester.pumpWidget(_app(_bar(0.9)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = _fill(tester);
      expect(mid, greaterThan(0.4));
      expect(mid, lessThan(0.9));
      await _finish(tester);
      expect(_fill(tester), closeTo(0.9, 1e-9));
    });

    testWidgets('a rebuild with the same value does nothing', (tester) async {
      await tester.pumpWidget(_app(_bar(0.5)));
      await _finish(tester);
      await tester.pumpWidget(_app(_bar(0.5)));
      await tester.pump();
      expect(_fill(tester), closeTo(0.5, 1e-9));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a new colour changes at once, without moving the fill', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_bar(1.0)));
      await _finish(tester);
      await tester.pumpWidget(_app(_bar(1.0, color: AppColors.secondary)));
      await tester.pump();
      expect(_fill(tester), 1.0);
      expect(tester.hasRunningAnimations, isFalse);
      final fill = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(FractionallySizedBox),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(fill.color, AppColors.secondary);
    });

    testWidgets('values outside 0..1 and NaN are kept inside the track', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_bar(3)));
      await _finish(tester);
      expect(_fill(tester), 1.0);

      await tester.pumpWidget(_app(_bar(double.nan)));
      await _finish(tester);
      expect(_fill(tester), 0.0);
    });

    testWidgets('with "Remove animations" the fill is there at once', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_bar(0.7), disableAnimations: true));
      await tester.pump();
      expect(_fill(tester), closeTo(0.7, 1e-9));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('it is hidden from screen readers', (tester) async {
      await tester.pumpWidget(_app(_bar(0.5)));
      expect(
        find.descendant(
          of: find.byType(AnimatedFillBar),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
    });
  });
}
