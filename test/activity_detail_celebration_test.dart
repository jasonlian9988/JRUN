import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/achievements.dart';
import 'package:JRun/domain/celebrations.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/activity_repository.dart';
import 'package:JRun/views/celebration/celebration_overlay.dart';
import 'package:JRun/views/history/activity_detail_screen.dart';

// The celebration on the detail screen after a save: shown once, right after
// the screen opens, never on a rebuild and never in preview mode. No Firebase
// is initialised here.

RunningActivity _activity({String id = 'saved-1'}) => RunningActivity(
      id: id,
      startedAt: DateTime(2026, 11, 18, 8),
      endedAt: DateTime(2026, 11, 18, 8, 30),
      durationSeconds: 1650,
      distanceKm: 5,
      route: const [
        GeoPoint(3.139, 101.686),
        GeoPoint(3.140, 101.687),
      ],
      weekId: '2026-W47',
      splitSeconds: const [330, 330, 330, 330, 330],
      isPending: true,
    );

class _FakeRepo implements ActivityRepository {
  @override
  Stream<RunningActivity?> watchActivity(String uid, String id) =>
      Stream.value(_activity(id: id));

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

final _firstRun = AchievementUnlocked(achievementsFor(
  runCount: 1,
  runs: const [],
  weekKm: 0,
  weeklyGoalKm: null,
).first);

Widget _detail({
  RunningActivity? activity,
  List<Celebration> celebrations = const [],
}) =>
    MaterialApp(
      home: ActivityDetailScreen(
        uid: 'u1',
        activity: activity ?? _activity(),
        repository: _FakeRepo(),
        celebrations: celebrations,
      ),
    );

Future<void> _open(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  await tester.pump(); // the post-frame callback pushes the overlay
  await tester.pump();
}

void main() {
  testWidgets('shown once after the screen opens, never again on a rebuild',
      (tester) async {
    await _open(tester, _detail(celebrations: [_firstRun]));
    expect(find.byType(CelebrationOverlay), findsOne);
    expect(find.text('First Run'), findsOne);

    // A rebuild of the screen (new widget, same place) keeps its state.
    await tester.pumpWidget(_detail(celebrations: [_firstRun]));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsOne,
        reason: 'still the first overlay, not a second one');

    await tester.pump(const Duration(milliseconds: 2616));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsNothing);

    await tester.pumpWidget(_detail(celebrations: [_firstRun]));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CelebrationOverlay), findsNothing,
        reason: 'closed for good');
    expect(find.byType(ActivityDetailScreen), findsOne);
  });

  testWidgets('nothing to celebrate: no overlay', (tester) async {
    await _open(tester, _detail());
    expect(find.byType(CelebrationOverlay), findsNothing);
  });

  testWidgets('a run that is not saved yet (preview) never celebrates',
      (tester) async {
    await _open(
        tester, _detail(activity: _activity(id: ''), celebrations: [_firstRun]));
    expect(find.byType(CelebrationOverlay), findsNothing);
  });
}
