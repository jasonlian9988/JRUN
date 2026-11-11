import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/theme/app_motion.dart';
import 'package:JRun/widgets/pressable_scale.dart';

const _target = Key('target');
const _pressable = Key('pressable');
const _outer = Key('outer');
const _inner = Key('inner');

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Widget _button(VoidCallback? onTap) => PressableScale(
  key: _pressable,
  onTap: onTap,
  builder: (context, tap) => GestureDetector(
    key: _target,
    onTap: tap,
    behavior: HitTestBehavior.opaque,
    child: const SizedBox(width: 120, height: 60),
  ),
);

/// A card with a button in its middle; both are PressableScale.
Widget _cardWithButton({
  VoidCallback? onCardTap,
  VoidCallback? onButtonTap,
}) => PressableScale(
  key: _outer,
  onTap: onCardTap,
  builder: (context, cardTap) => GestureDetector(
    onTap: cardTap,
    behavior: HitTestBehavior.opaque,
    child: SizedBox(
      width: 240,
      height: 160,
      child: Center(
        child: PressableScale(
          key: _inner,
          onTap: onButtonTap,
          builder: (context, buttonTap) => GestureDetector(
            onTap: buttonTap,
            behavior: HitTestBehavior.opaque,
            child: const SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    ),
  ),
);

/// The scale that is drawn right now for the PressableScale with [key].
double _scaleOf(WidgetTester tester, Key key) => tester
    .widget<ScaleTransition>(
      find
          .descendant(
            of: find.byKey(key),
            matching: find.byType(ScaleTransition),
          )
          .first,
    )
    .scale
    .value;

/// Puts a finger down on [finder] and lets the press animation finish. The
/// implicit animation only starts on the first frame after the state change,
/// so one pump starts it and the next one lets it run.
Future<TestGesture> _press(WidgetTester tester, Finder finder) async {
  final press = await tester.startGesture(tester.getCenter(finder));
  await tester.pump();
  await tester.pump(AppMotion.short);
  return press;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppMotion.short);
}

/// Records what is sent to the platform's haptic channel.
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

void main() {
  group('PressableScale', () {
    testWidgets('a tap calls onTap once and gives one light haptic tick', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      var taps = 0;
      await tester.pumpWidget(_app(_button(() => taps++)));
      await tester.tap(find.byKey(_target));
      await tester.pump();
      expect(taps, 1);
      expect(haptics, ['HapticFeedbackType.lightImpact']);
    });

    testWidgets('onTap null: nothing happens, no scale, no haptic', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(_app(_button(null)));
      final press = await _press(tester, find.byKey(_target));
      expect(_scaleOf(tester, _pressable), 1.0);
      await press.up();
      await tester.pump();
      expect(haptics, isEmpty);
    });

    testWidgets('the child shrinks while pressed and returns on release', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_button(() {})));
      expect(_scaleOf(tester, _pressable), 1.0);

      final press = await tester.startGesture(
        tester.getCenter(find.byKey(_target)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final mid = _scaleOf(tester, _pressable);
      expect(mid, lessThan(1.0), reason: 'it should already be shrinking');
      expect(mid, greaterThan(PressableScale.pressedScale));

      await tester.pump(AppMotion.short);
      expect(_scaleOf(tester, _pressable), closeTo(PressableScale.pressedScale, 1e-9));

      await press.up();
      await _settle(tester);
      expect(_scaleOf(tester, _pressable), closeTo(1.0, 1e-9));
    });

    testWidgets('a cancelled press goes back too', (tester) async {
      await tester.pumpWidget(_app(_button(() {})));
      final press = await _press(tester, find.byKey(_target));
      expect(_scaleOf(tester, _pressable), closeTo(PressableScale.pressedScale, 1e-9));
      await press.cancel();
      await _settle(tester);
      expect(_scaleOf(tester, _pressable), closeTo(1.0, 1e-9));
    });

    testWidgets('a drag (scrolling) releases the press and is not a tap', (
      tester,
    ) async {
      final haptics = _recordHaptics(tester);
      var taps = 0;
      await tester.pumpWidget(_app(_button(() => taps++)));
      final press = await _press(tester, find.byKey(_target));
      expect(_scaleOf(tester, _pressable), closeTo(PressableScale.pressedScale, 1e-9));

      await press.moveBy(const Offset(0, 40));
      await _settle(tester);
      expect(_scaleOf(tester, _pressable), closeTo(1.0, 1e-9));

      await press.up();
      await tester.pump();
      expect(taps, 0);
      expect(haptics, isEmpty);
    });

    testWidgets('with "Remove animations" the change is instant', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_button(() {}), disableAnimations: true));
      final press = await tester.startGesture(
        tester.getCenter(find.byKey(_target)),
      );
      await tester.pump(); // one frame, no time passes
      expect(_scaleOf(tester, _pressable), PressableScale.pressedScale);
      await press.up();
      await tester.pump();
      expect(_scaleOf(tester, _pressable), 1.0);
    });

    testWidgets('it turns off while pressed when onTap becomes null', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_button(() {})));
      final press = await _press(tester, find.byKey(_target));
      expect(_scaleOf(tester, _pressable), closeTo(PressableScale.pressedScale, 1e-9));
      await tester.pumpWidget(_app(_button(null)));
      await _settle(tester);
      expect(_scaleOf(tester, _pressable), closeTo(1.0, 1e-9));
      await press.up();
    });
  });

  group('PressableScale inside PressableScale (a button on a card)', () {
    testWidgets('pressing the button scales only the button', (tester) async {
      final haptics = _recordHaptics(tester);
      var card = 0;
      var button = 0;
      await tester.pumpWidget(
        _app(_cardWithButton(onCardTap: () => card++, onButtonTap: () => button++)),
      );

      final press = await _press(tester, find.byKey(_inner));
      expect(_scaleOf(tester, _inner), closeTo(PressableScale.pressedScale, 1e-9));
      expect(_scaleOf(tester, _outer), 1.0);

      await press.up();
      await _settle(tester);
      expect(button, 1);
      expect(card, 0);
      expect(haptics, ['HapticFeedbackType.lightImpact'], reason: 'one tick, not two');
      expect(_scaleOf(tester, _inner), closeTo(1.0, 1e-9));
    });

    testWidgets('pressing the card outside the button scales only the card', (
      tester,
    ) async {
      var card = 0;
      await tester.pumpWidget(
        _app(_cardWithButton(onCardTap: () => card++, onButtonTap: () {})),
      );
      final corner = tester.getTopLeft(find.byKey(_outer)) + const Offset(10, 10);
      final press = await tester.startGesture(corner);
      await tester.pump();
      await tester.pump(AppMotion.short);
      expect(_scaleOf(tester, _outer), closeTo(PressableScale.pressedScale, 1e-9));
      expect(_scaleOf(tester, _inner), 1.0);
      await press.up();
      await tester.pump();
      expect(card, 1);
    });

    testWidgets('a disabled button does not claim the press', (tester) async {
      await tester.pumpWidget(
        _app(_cardWithButton(onCardTap: () {}, onButtonTap: null)),
      );
      final press = await _press(tester, find.byKey(_inner));
      expect(_scaleOf(tester, _outer), closeTo(PressableScale.pressedScale, 1e-9));
      await press.up();
    });
  });
}
