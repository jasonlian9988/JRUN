import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/personal_bests.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/views/profile/achievements_section.dart';
import 'package:JRun/views/profile/medal_image.dart';
import 'package:JRun/widgets/animated_fill_bar.dart';

Widget _app(Widget child, {double width = 360}) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(child: child),
          ),
        ),
      ),
    );

void _screen(WidgetTester tester, {double width = 400, double height = 1400}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// 3 runs saved, best single run 7.4 km, goal 20 km, 12.4 km this week.
final _some = achievementsFor(
  runCount: 3,
  runs: const [PredictionRun(distanceKm: 7.4, durationSeconds: 2664)],
  weekKm: 12.4,
  weeklyGoalKm: 20,
);

void main() {
  group('achievement cards', () {
    testWidgets('five cards with title and state; locked ones show progress',
        (tester) async {
      _screen(tester);
      await tester.pumpWidget(
          _app(AchievementGrid(achievements: _some, onTap: (_) {})));
      await tester.pump();

      for (final title in [
        'First Run',
        '5K Finisher',
        '10K Finisher',
        '10 Runs',
        'Weekly Goal Reached',
      ]) {
        expect(find.text(title), findsOne, reason: title);
      }
      expect(find.text('Unlocked'), findsNWidgets(2)); // First Run, 5K
      expect(find.text('7.4 / 10 km best single run'), findsOne);
      expect(find.text('3 / 10 runs'), findsOne);
      expect(find.text('12.4 / 20 km this week'), findsOne);
      // A thin progress bar for each locked card only.
      expect(find.byType(AnimatedFillBar), findsNWidgets(3));
    });

    testWidgets('locked medals are grey and faded, unlocked ones are not',
        (tester) async {
      _screen(tester);
      await tester.pumpWidget(
          _app(AchievementGrid(achievements: _some, onTap: (_) {})));
      final medals = tester.widgetList<MedalImage>(find.byType(MedalImage));
      expect(medals.where((m) => m.locked), hasLength(3));
      expect(
        find.descendant(
            of: find.byType(MedalImage), matching: find.byType(ColorFiltered)),
        findsNWidgets(3),
      );
    });

    testWidgets('tap opens the description in a bottom sheet', (tester) async {
      _screen(tester);
      Achievement? tapped;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => SingleChildScrollView(
              child: AchievementGrid(
                achievements: _some,
                onTap: (a) {
                  tapped = a;
                  showAchievementSheet(context, a);
                },
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('10 Runs'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tapped!.id, AchievementId.tenRuns);
      expect(find.text('Save 10 runs.'), findsOne);
      expect(find.text('Got it'), findsOne);
    });

    testWidgets('a semantics label says locked or unlocked', (tester) async {
      _screen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
          _app(AchievementGrid(achievements: _some, onTap: (_) {})));
      expect(find.bySemanticsLabel('First Run, unlocked'), findsOne);
      expect(find.bySemanticsLabel('10 Runs, locked, 3 / 10 runs'), findsOne);
      handle.dispose();
    });

    testWidgets('2 columns on a phone, 5 on a wide tablet', (tester) async {
      _screen(tester, width: 1200);
      double cardWidth(double screen) =>
          tester.getSize(find.byType(AchievementCard).first).width;

      await tester.pumpWidget(_app(
          AchievementGrid(achievements: _some, onTap: (_) {}),
          width: 328));
      expect(cardWidth(328), closeTo((328 - 12) / 2, 0.01));

      await tester.pumpWidget(_app(
          AchievementGrid(achievements: _some, onTap: (_) {}),
          width: 800));
      expect(cardWidth(800), closeTo((800 - 4 * 12) / 5, 0.01));
      expect(tester.takeException(), isNull);
    });
  });

  group('personal best cards', () {
    testWidgets('"--" before any record, values once set', (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(const PersonalBestRow(bests: PersonalBests.empty)));
      expect(find.text('--'), findsNWidgets(4));
      for (final t in [
        'Longest distance',
        'Longest time',
        'Fastest 1 km',
        'Fastest 5 km',
      ]) {
        expect(find.text(t), findsOne, reason: t);
      }

      const bests = PersonalBests({
        PersonalBestKind.longestDistance: PersonalBest(
            kind: PersonalBestKind.longestDistance, value: 5.27, activityId: 'a'),
        PersonalBestKind.fastest1k: PersonalBest(
            kind: PersonalBestKind.fastest1k, value: 298, activityId: 'a'),
      });
      await tester.pumpWidget(_app(const PersonalBestRow(bests: bests)));
      expect(find.text('5.27'), findsOne);
      expect(find.text('4:58'), findsOne);
      expect(find.text('--'), findsNWidgets(2));
    });

    testWidgets('scrolls sideways on a phone, fits in one row on a tablet',
        (tester) async {
      _screen(tester, width: 1200);
      await tester.pumpWidget(
          _app(const PersonalBestRow(bests: PersonalBests.empty), width: 328));
      expect(
        find.descendant(
            of: find.byType(PersonalBestRow),
            matching: find.byType(SingleChildScrollView)),
        findsOne,
      );

      await tester.pumpWidget(
          _app(const PersonalBestRow(bests: PersonalBests.empty), width: 800));
      expect(
        find.descendant(
            of: find.byType(PersonalBestRow),
            matching: find.byType(SingleChildScrollView)),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a missing medal image shows the fallback icon, no error',
      (tester) async {
    await tester.pumpWidget(_app(const MedalImage(
      asset: 'assets/medals/does_not_exist.png',
      fallbackIcon: Icons.emoji_events_outlined,
    )));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.emoji_events_outlined), findsOne);
    expect(tester.takeException(), isNull);
  });

  test('every achievement and record has a medal and a fallback icon', () {
    for (final id in AchievementId.values) {
      expect(achievementMedalAssets[id], startsWith('assets/medals/'));
      expect(achievementFallbackIcons[id], isNotNull);
    }
    for (final kind in PersonalBestKind.values) {
      expect(personalBestMedalAssets[kind], startsWith('assets/medals/'));
      expect(personalBestFallbackIcons[kind], isNotNull);
    }
  });
}
