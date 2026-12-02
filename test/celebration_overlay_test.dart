import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/celebrations.dart';
import 'package:JRun/domain/personal_bests.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/views/celebration/celebration_motion.dart';
import 'package:JRun/views/celebration/celebration_overlay.dart';
import 'package:JRun/views/celebration/celebration_particles.dart';

final _finisher = AchievementUnlocked(achievementsFor(
  runCount: 1,
  runs: const [PredictionRun(distanceKm: 5.2, durationSeconds: 1800)],
  weekKm: 0,
  weeklyGoalKm: null,
).firstWhere((a) => a.id == AchievementId.finisher5k));

const _fastestKm = RecordBroken(BrokenRecord(
  kind: PersonalBestKind.fastest1k,
  oldValue: 302,
  newValue: 288,
  activityId: 'r1',
));

/// The whole timeline plus one frame: a controller is only done after MORE
/// than its duration.
const _toEnd = Duration(milliseconds: 2616);

Duration _at(double t) =>
    Duration(milliseconds: (celebrationDuration.inMilliseconds * t).round());

void _screen(WidgetTester tester, {double width = 360, double height = 720}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Records the haptic ticks sent to the platform.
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
    () => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return calls;
}

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child,
        ),
      ),
    );

Finder get _confetti => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is CelebrationPainter);

int _mediumTicks(List<String> haptics) =>
    haptics.where((h) => h == 'HapticFeedbackType.mediumImpact').length;

void main() {
  testWidgets('an unlocked achievement: texts, confetti, one haptic tick, '
      'Continue only at the end and only once', (tester) async {
    _screen(tester);
    final haptics = _recordHaptics(tester);
    var done = 0;
    await tester.pumpWidget(_app(
      CelebrationOverlay(items: [_finisher], onDone: () => done++),
    ));

    expect(find.text('ACHIEVEMENT UNLOCKED'), findsOne);
    expect(find.text('5K Finisher'), findsOne);
    expect(find.text('You finished a single run of 5 km or more.'), findsOne);
    expect(find.textContaining('OF'), findsNothing, reason: 'one item: no counter');
    expect(_confetti, findsOne);
    expect(_mediumTicks(haptics), 0, reason: 'the badge is not there yet');

    await tester.pump(_at(0.1));
    expect(_mediumTicks(haptics), 1);

    // "Continue" is still hidden: a tap does nothing.
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pump();
    expect(done, 0);

    await tester.pump(_toEnd);
    expect(_mediumTicks(haptics), 1, reason: 'one tick per badge');
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(done, 1);
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pump();
    expect(done, 1, reason: 'closing twice would also pop the detail screen');
  });

  testWidgets('several items play one after another with "1 OF N"',
      (tester) async {
    _screen(tester);
    final haptics = _recordHaptics(tester);
    var done = 0;
    await tester.pumpWidget(_app(CelebrationOverlay(
      items: [_finisher, _fastestKm],
      onDone: () => done++,
    )));
    expect(find.text('1 OF 2'), findsOne);
    expect(find.text('5K Finisher'), findsOne);

    await tester.pump(_toEnd);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(done, 0);
    expect(find.text('2 OF 2'), findsOne);
    expect(find.text('Fastest 1 km'), findsOne);
    expect(find.text('5K Finisher'), findsNothing);

    // The second one starts from the beginning again.
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pump();
    expect(done, 0);
    await tester.pump(_at(0.1));
    expect(_mediumTicks(haptics), 2);

    await tester.pump(_toEnd);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('a new personal best shows old -> new in its unit',
      (tester) async {
    _screen(tester);
    await tester.pumpWidget(_app(
      CelebrationOverlay(items: const [_fastestKm], onDone: () {}),
    ));
    await tester.pump(_toEnd);
    expect(find.text('NEW PERSONAL BEST'), findsOne);
    expect(find.text('Fastest 1 km'), findsOne);
    expect(find.text('5:02 /km'), findsOne);
    expect(find.text('4:48 /km'), findsOne);
    expect(
      find.bySemanticsLabel('Previous best 5:02 /km, new best 4:48 /km'),
      findsOne,
    );
  });

  testWidgets('reduced motion: end state at once, no confetti or streamers',
      (tester) async {
    _screen(tester);
    final haptics = _recordHaptics(tester);
    var done = 0;
    await tester.pumpWidget(_app(
      CelebrationOverlay(items: [_finisher], onDone: () => done++),
      reduced: true,
    ));
    await tester.pump();

    expect(_confetti, findsNothing);
    expect(_mediumTicks(haptics), 1);
    final textOpacity = tester.widget<Opacity>(find
        .ancestor(of: find.text('5K Finisher'), matching: find.byType(Opacity))
        .first);
    expect(textOpacity.opacity, 1);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('closing in the middle disposes the controller', (tester) async {
    _screen(tester);
    await tester.pumpWidget(_app(
      CelebrationOverlay(items: [_finisher], onDone: () {}),
    ));
    await tester.pump(_at(0.4));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(_toEnd);
    expect(tester.takeException(), isNull);
  });

  for (final (name, w, h) in [
    ('phone', 360.0, 720.0),
    ('phone in landscape', 740.0, 360.0),
    ('tablet', 1200.0, 1900.0),
  ]) {
    testWidgets('fits on a $name', (tester) async {
      _screen(tester, width: w, height: h);
      await tester.pumpWidget(_app(
        CelebrationOverlay(items: [_finisher, _fastestKm], onDone: () {}),
      ));
      for (var i = 0; i < 6; i++) {
        await tester.pump(_at(0.15));
      }
      await tester.pump(_toEnd);
      expect(tester.takeException(), isNull);
      expect(find.text('Continue').hitTestable(), findsOne);
    });
  }

  testWidgets('showCelebrations: nothing for an empty list; the route closes '
      'after the last Continue', (tester) async {
    _screen(tester);
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        ctx = c;
        return const Scaffold(body: Text('Run detail'));
      }),
    ));

    showCelebrations(ctx, const []);
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsNothing);

    showCelebrations(ctx, [_finisher]);
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsOne);
    await tester.pump(_toEnd);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsNothing);
    expect(find.text('Run detail'), findsOne);
  });
}
