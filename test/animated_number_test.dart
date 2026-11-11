import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/theme/app_text.dart';
import 'package:JRun/widgets/animated_number.dart';
import 'package:JRun/widgets/stat_value.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Widget _number(double value) => AnimatedNumber(
  value: value,
  builder: (context, v) => Text(v.toStringAsFixed(1), key: const Key('n')),
);

double _shown(WidgetTester tester) =>
    double.parse(tester.widget<Text>(find.byKey(const Key('n'))).data!);

void main() {
  group('AnimatedNumber', () {
    testWidgets('the first build shows the value at once, no count from zero', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_number(12.4)));
      expect(_shown(tester), 12.4);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a rebuild with the same value does not animate', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_number(12.4)));
      await tester.pumpWidget(_app(_number(12.4)));
      await tester.pump();
      expect(_shown(tester), 12.4);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a new value counts from the old one and settles on the new', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_number(10)));
      await tester.pumpWidget(_app(_number(20)));
      await tester.pump(); // the animation starts on this frame
      await tester.pump(const Duration(milliseconds: 150));
      final mid = _shown(tester);
      expect(mid, greaterThan(10));
      expect(mid, lessThan(20));

      await tester.pump(AppMotion.long);
      expect(_shown(tester), 20);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('it can count down too', (tester) async {
      await tester.pumpWidget(_app(_number(20)));
      await tester.pumpWidget(_app(_number(0)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final mid = _shown(tester);
      expect(mid, lessThan(20));
      expect(mid, greaterThan(0));
      await tester.pump(AppMotion.long);
      expect(_shown(tester), 0);
    });

    testWidgets('a change in the middle of a count continues from there', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_number(0)));
      await tester.pumpWidget(_app(_number(100)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final atChange = _shown(tester);
      await tester.pumpWidget(_app(_number(0)));
      await tester.pump();
      // No jump back to the old start or to the end: it heads for 0 from here.
      expect(_shown(tester), closeTo(atChange, 5));
      await tester.pump(AppMotion.long);
      expect(_shown(tester), 0);
    });

    testWidgets('with "Remove animations" the new value shows at once', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_number(10), disableAnimations: true));
      await tester.pumpWidget(_app(_number(20), disableAnimations: true));
      await tester.pump();
      expect(_shown(tester), 20);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('inside a StatValue a changing width never overflows', (
      tester,
    ) async {
      Widget big(double km) => SizedBox(
        width: 70, // narrower than "1234.5 km" at 72 px
        child: AnimatedNumber(
          value: km,
          builder: (context, v) => StatValue(
            value: v.toStringAsFixed(1),
            valueStyle: AppText.number(72),
            unit: 'km',
          ),
        ),
      );
      await tester.pumpWidget(_app(big(9.9)));
      await tester.pumpWidget(_app(big(1234.5)));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.takeException(), isNull, reason: 'frame $i');
      }
    });
  });
}
