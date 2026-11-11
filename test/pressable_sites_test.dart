import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/views/events/event_widgets.dart';
import 'package:JRun/widgets/auth_widgets.dart';
import 'package:JRun/widgets/jrun_bottom_nav.dart';
import 'package:JRun/widgets/pressable_scale.dart';
import 'package:JRun/widgets/run_row.dart';

// The real widgets that got press feedback: their tapping, size and
// accessibility must be what they were before.

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topCenter, child: child),
  ),
);

List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

/// The scale drawn right now by the first PressableScale found by [finder].
double _scale(WidgetTester tester, Finder finder) => tester
    .widget<ScaleTransition>(
      find
          .descendant(of: finder, matching: find.byType(ScaleTransition))
          .first,
    )
    .scale
    .value;

Future<TestGesture> _press(WidgetTester tester, Finder finder) async {
  final press = await tester.startGesture(tester.getCenter(finder));
  await tester.pump();
  await tester.pump(AppMotion.short);
  return press;
}

RunningActivity _run() {
  final at = DateTime.utc(2026, 10, 28, 0, 30);
  return RunningActivity(
    id: 'r1',
    startedAt: at,
    endedAt: at.add(const Duration(minutes: 25)),
    durationSeconds: 1500,
    distanceKm: 5,
    route: const [],
    weekId: '2026-W44',
  );
}

void main() {
  group('PillButton', () {
    testWidgets('a tap calls onPressed once, with one light haptic tick', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      var taps = 0;
      await tester.pumpWidget(
        _app(PillButton(label: 'Start', onPressed: () => taps++)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(taps, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('it scales while pressed and keeps its 56 px height', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(PillButton(label: 'Start', onPressed: () {})),
      );
      final layoutBefore = tester.getSize(find.byType(PillButton));
      expect(layoutBefore.height, 56);

      final press = await _press(tester, find.byType(PillButton));
      expect(
        _scale(tester, find.byType(PillButton)),
        closeTo(PressableScale.pressedScale, 1e-9),
      );
      // The layout size is unchanged: the scale is a paint transform only.
      expect(tester.getSize(find.byType(PillButton)), layoutBefore);
      await press.up();
      await tester.pump(AppMotion.short);
    });

    testWidgets('while loading it ignores taps and gives no feedback', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      var taps = 0;
      await tester.pumpWidget(
        _app(PillButton(label: 'Start', loading: true, onPressed: () => taps++)),
      );
      final press = await _press(tester, find.byType(PillButton));
      expect(_scale(tester, find.byType(PillButton)), 1.0);
      await press.up();
      await tester.pump();
      expect(taps, 0);
      expect(haptics, isEmpty);
    });

    testWidgets('without onPressed it is disabled', (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(_app(const PillButton(label: 'Go', onPressed: null)));
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(haptics, isEmpty);
    });

    testWidgets('a screen reader can still activate it', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _app(PillButton(label: 'Start', onPressed: () => taps++)),
      );
      // One node called "Start" that supports tap, as before the change.
      tester.semantics.tap(find.semantics.byLabel('Start'));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('bottom navigation Run button', () {
    testWidgets('a tap calls onRun once, with a haptic tick', (tester) async {
      final haptics = _recordHaptics(tester);
      var runs = 0;
      await tester.pumpWidget(
        _app(
          JRunBottomNav(currentIndex: 0, onTab: (_) {}, onRun: () => runs++),
        ),
      );
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      expect(runs, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('only the 56 px circle scales while pressed, not the tabs', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(JRunBottomNav(currentIndex: 0, onTab: (_) {}, onRun: () {})),
      );
      final runButton = find.byType(PressableScale);
      expect(runButton, findsOneWidget, reason: 'the four tabs keep their ripple');
      expect(tester.getSize(runButton), const Size(56, 56));

      final press = await _press(tester, runButton);
      expect(_scale(tester, runButton), closeTo(PressableScale.pressedScale, 1e-9));
      expect(tester.getSize(runButton), const Size(56, 56));
      await press.up();
      await tester.pump(AppMotion.short);
    });

    testWidgets('it keeps the "Run" button label for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(JRunBottomNav(currentIndex: 0, onTab: (_) {}, onRun: () {})),
      );
      expect(find.bySemanticsLabel('Run'), findsWidgets);
      handle.dispose();
    });
  });

  group('RunRow', () {
    testWidgets('a tap calls onTap once, with a haptic tick', (tester) async {
      final haptics = _recordHaptics(tester);
      var taps = 0;
      await tester.pumpWidget(
        _app(
          RunRow(activity: _run(), showDivider: true, onTap: () => taps++),
        ),
      );
      await tester.tap(find.byType(RunRow));
      await tester.pump();
      expect(taps, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('the row scales while pressed', (tester) async {
      await tester.pumpWidget(
        _app(RunRow(activity: _run(), showDivider: false, onTap: () {})),
      );
      final press = await _press(tester, find.byType(RunRow));
      expect(
        _scale(tester, find.byType(RunRow)),
        closeTo(PressableScale.pressedScale, 1e-9),
      );
      await press.up();
      await tester.pump(AppMotion.short);
    });
  });

  group('EventCard', () {
    Widget card({VoidCallback? onTap}) => EventCard(
      onTap: onTap,
      child: const SizedBox(width: 300, height: 80),
    );

    testWidgets('a card that can be tapped scales while pressed', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_app(card(onTap: () => taps++)));
      final press = await _press(tester, find.byType(EventCard));
      expect(
        _scale(tester, find.byType(EventCard)),
        closeTo(PressableScale.pressedScale, 1e-9),
      );
      await press.up();
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('an information card (no onTap) gives no press feedback', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(_app(card()));
      final press = await _press(tester, find.byType(EventCard));
      expect(_scale(tester, find.byType(EventCard)), 1.0);
      await press.up();
      await tester.pump();
      expect(haptics, isEmpty);
    });
  });
}
