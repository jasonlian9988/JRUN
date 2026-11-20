import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/activity_repository.dart';
import 'package:JRun/views/history/activity_detail_screen.dart';
import 'package:JRun/views/run/run_review_bar.dart';
import 'package:JRun/widgets/auth_widgets.dart';

// The detail screen in preview mode: the run after "hold Finish", not saved
// yet. No Firebase is initialised in these tests, so any attempt to reach
// Firestore would throw and fail them.

RunningActivity _activity({
  String id = '',
  double km = 5,
  int seconds = 1650, // 5:30 per km
  bool pending = false,
}) =>
    RunningActivity(
      id: id,
      // Local time on purpose: the title ("Morning run") is derived from the
      // local hour, so 08:00 is a morning run in every time zone.
      startedAt: DateTime(2026, 11, 13, 8),
      endedAt: DateTime(2026, 11, 13, 8, 30),
      durationSeconds: seconds,
      distanceKm: km,
      route: const [
        GeoPoint(3.139, 101.686),
        GeoPoint(3.140, 101.687),
        GeoPoint(3.141, 101.686),
      ],
      weekId: '2026-W46',
      splitSeconds: const [330, 330, 330, 330, 330],
      isPending: pending,
    );

class _FakeRepo implements ActivityRepository {
  _FakeRepo(this.activity);
  final RunningActivity activity;
  int watches = 0;

  @override
  Stream<RunningActivity?> watchActivity(String uid, String id) {
    watches++;
    return Stream.value(activity);
  }

  @override
  Stream<List<RunningActivity>> watchActivities(String uid, {int limit = 30}) =>
      const Stream.empty();

  @override
  Future<RunningActivity> saveActivity({
    required String uid,
    required String displayName,
    required RunningActivity activity,
  }) async =>
      throw StateError('a detail screen must never save');
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pump();
}

Widget _review({
  RunningActivity? activity,
  bool saving = false,
  String? error,
  VoidCallback? onSave,
  VoidCallback? onDiscard,
}) {
  final a = activity ?? _activity();
  return ActivityDetailScreen.review(
    uid: 'u1',
    activity: a,
    reviewBar: RunReviewBar(
      activity: a,
      saving: saving,
      error: error,
      onSave: onSave ?? () {},
      onDiscard: onDiscard ?? () {},
    ),
  );
}

void main() {
  group('preview mode', () {
    testWidgets('builds with an id-less run, without touching Firestore',
        (tester) async {
      await _pump(tester, _review());

      expect(tester.takeException(), isNull);
      expect(find.text('Save run'), findsOneWidget);
      expect(find.text('Discard'), findsOneWidget);
      // The run itself is shown by the normal detail widgets.
      expect(find.text('Morning run'), findsOneWidget);
      expect(find.text('Duration'), findsOneWidget);
    });

    testWidgets('has no back button and no sync chip, but a "Review run" chip',
        (tester) async {
      await _pump(tester, _review());

      expect(find.byTooltip('Back'), findsNothing);
      expect(find.text('Waiting to sync'), findsNothing);
      expect(find.text('Synced'), findsNothing);
      expect(find.text('Review run'), findsOneWidget);
    });

    testWidgets('any activity without an id is a preview', (tester) async {
      // Even through the normal constructor: no repository is created, so
      // there is no invalid document path.
      await _pump(
        tester,
        ActivityDetailScreen(uid: 'u1', activity: _activity()),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Review run'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
    });

    testWidgets('the bar is the Scaffold bottom bar: the sheet sits above it',
        (tester) async {
      await _pump(tester, _review());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.bottomNavigationBar, isA<RunReviewBar>());

      final sheet = tester.getRect(find.byType(DraggableScrollableSheet));
      final bar = tester.getRect(find.byType(RunReviewBar));
      expect(sheet.bottom, lessThanOrEqualTo(bar.top + 0.5));
      expect(bar.bottom, closeTo(1600, 0.5));
    });

    testWidgets('a saved run (with an id) still has the back button and the '
        'sync chip', (tester) async {
      final saved = _activity(id: 'a1');
      final repo = _FakeRepo(saved);
      await _pump(
        tester,
        ActivityDetailScreen(uid: 'u1', activity: saved, repository: repo),
      );

      expect(repo.watches, 1);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
      expect(find.text('Review run'), findsNothing);
      expect(find.text('Save run'), findsNothing);
      expect(tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
          isNull);
    });
  });

  group('review bar', () {
    testWidgets('Save run and Discard call their callbacks', (tester) async {
      var saves = 0;
      var discards = 0;
      await _pump(
        tester,
        _review(onSave: () => saves++, onDiscard: () => discards++),
      );

      await tester.tap(find.text('Save run'));
      await tester.pump();
      expect((saves, discards), (1, 0));

      await tester.tap(find.text('Discard'));
      await tester.pump();
      expect((saves, discards), (1, 1));
    });

    testWidgets('a normal run shows no hint', (tester) async {
      await _pump(tester, _review());
      expect(find.textContaining('unusually fast'), findsNothing);
      expect(find.textContaining('very slow'), findsNothing);
      expect(find.textContaining('under 1 km'), findsNothing);
    });

    testWidgets('hints are shown above the buttons, pace hint first',
        (tester) async {
      // 0.6 km in 60 s is 1:40 per km: fast and short.
      await _pump(tester, _review(activity: _activity(km: 0.6, seconds: 60)));

      final fast = find.textContaining('unusually fast');
      final short = find.textContaining('under 1 km');
      expect(fast, findsOneWidget);
      expect(short, findsOneWidget);
      expect(tester.getTopLeft(fast).dy, lessThan(tester.getTopLeft(short).dy));
      expect(tester.getTopLeft(short).dy,
          lessThan(tester.getTopLeft(find.text('Save run')).dy));
    });

    testWidgets('a hint never disables Save run', (tester) async {
      var saves = 0;
      await _pump(
        tester,
        _review(
          activity: _activity(km: 0.6, seconds: 60),
          onSave: () => saves++,
        ),
      );

      await tester.tap(find.text('Save run'));
      expect(saves, 1);
    });

    testWidgets('while saving: loading button, both buttons disabled',
        (tester) async {
      var taps = 0;
      await _pump(
        tester,
        _review(saving: true, onSave: () => taps++, onDiscard: () => taps++),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Save run'), findsNothing);
      expect(
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'Discard'))
            .onPressed,
        isNull,
      );
      expect(tester.widget<PillButton>(find.byType(PillButton)).loading, isTrue);
      await tester.tap(find.byType(PillButton), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('after a failed save: the error, "Retry save" and Discard',
        (tester) async {
      var saves = 0;
      var discards = 0;
      await _pump(
        tester,
        _review(
          error: 'Could not save your run. Check your connection and try again.',
          onSave: () => saves++,
          onDiscard: () => discards++,
        ),
      );

      expect(find.text('Could not save your run. Check your connection and '
          'try again.'), findsOneWidget);
      expect(find.text('Retry save'), findsOneWidget);
      expect(find.text('Save run'), findsNothing);

      await tester.tap(find.text('Retry save'));
      await tester.tap(find.text('Discard'));
      await tester.pump();
      expect((saves, discards), (1, 1));
    });
  });
}
