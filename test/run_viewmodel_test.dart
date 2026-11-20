import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:JRun/domain/run_session.dart';
import 'package:JRun/models/running_activity.dart';
import 'package:JRun/repositories/activity_repository.dart';
import 'package:JRun/services/location_tracking_service.dart';
import 'package:JRun/viewmodels/run_viewmodel.dart';

// The review step: finish() only stops the run, the user then saves or
// discards it. No Firebase and no GPS are needed: both are replaced by fakes.

/// 10 m (about 0.00009 degrees of latitude) per step.
const _step = 0.00009;

Position _fix(double lat, {double accuracy = 5}) => Position(
      longitude: 101.6869,
      latitude: lat,
      timestamp: DateTime(2026),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

class FakeLocation implements LocationTrackingService {
  final controller = StreamController<Position>.broadcast();

  @override
  Future<LocationAccessResult> ensureAccess() async =>
      LocationAccessResult.granted;

  @override
  Stream<Position> getLocationStream({bool foreground = true}) =>
      controller.stream;
}

class FakeActivities implements ActivityRepository {
  int saveCalls = 0;

  /// Thrown by the next save when set.
  Object? failWith;

  /// When set, a save waits for it: a write that is still in flight.
  Completer<void>? gate;

  @override
  Future<RunningActivity> saveActivity({
    required String uid,
    required String displayName,
    required RunningActivity activity,
  }) async {
    saveCalls++;
    await gate?.future;
    final error = failWith;
    if (error != null) throw error;
    return RunningActivity(
      id: 'saved-$saveCalls',
      startedAt: activity.startedAt,
      endedAt: activity.endedAt,
      durationSeconds: activity.durationSeconds,
      distanceKm: activity.distanceKm,
      route: activity.route,
      weekId: activity.weekId,
      splitSeconds: activity.splitSeconds,
      maxGapSeconds: activity.maxGapSeconds,
      isPending: true,
    );
  }

  @override
  Stream<List<RunningActivity>> watchActivities(String uid, {int limit = 30}) =>
      const Stream.empty();

  @override
  Stream<RunningActivity?> watchActivity(String uid, String id) =>
      const Stream.empty();
}

/// A RunViewModel with a fake clock, fake GPS and a fake repository.
class _Harness {
  _Harness() {
    vm = RunViewModel(
      uid: 'u1',
      displayName: 'Test Runner',
      location: location,
      activities: repo,
      session: RunSession(now: () => now),
    );
  }

  // Friday 13 Nov 2026, 08:00: week 2026-W46 in any time zone.
  var now = DateTime(2026, 11, 13, 8);
  final location = FakeLocation();
  final repo = FakeActivities();
  late final RunViewModel vm;
  var _steps = 0;

  /// Lets a stream event reach the ViewModel.
  Future<void> _deliver() => Future<void>.delayed(Duration.zero);

  /// GPS preview, then Start.
  Future<void> startRun() async {
    await vm.init();
    location.controller.add(_fix(3.139));
    await _deliver();
    await vm.start();
  }

  /// Walks north: one fix every 3 s, 10 m apart.
  Future<void> walk(int fixes) async {
    for (var i = 0; i < fixes; i++) {
      now = now.add(const Duration(seconds: 3));
      _steps++;
      location.controller.add(_fix(3.139 + _steps * _step));
      await _deliver();
    }
  }

  /// A run of about 170 m in 60 s that is long enough to be saved.
  Future<void> runAndFinish() async {
    await startRun();
    await walk(20);
    await vm.finish();
  }
}

_Harness _harness() {
  final h = _Harness();
  addTearDown(() async {
    h.vm.dispose();
    await h.location.controller.close();
  });
  return h;
}

void main() {
  group('finish', () {
    test('goes to review, keeps the run and writes nothing', () async {
      final h = _harness();
      await h.startRun();
      await h.walk(20);
      expect(h.vm.phase, RunPhase.running);
      expect(h.vm.isTooShort, isFalse);

      await h.vm.finish();

      expect(h.vm.phase, RunPhase.review);
      expect(h.repo.saveCalls, 0);
      final pending = h.vm.pendingActivity!;
      expect(pending.id, '');
      expect(pending.distanceKm, h.vm.distanceKm);
      expect(pending.distanceKm * 1000, greaterThan(50));
      expect(pending.durationSeconds, h.vm.elapsedSeconds);
      expect(pending.durationSeconds, greaterThanOrEqualTo(30));
      expect(pending.route, isNotEmpty);
      expect(pending.weekId, '2026-W46');
    });

    test('the phase is review at once, before the stream has finished cancelling',
        () async {
      final h = _harness();
      await h.startRun();
      await h.walk(20);

      final done = h.vm.finish();
      expect(h.vm.phase, RunPhase.review);
      await done;
    });

    test('the distance does not change after finish()', () async {
      final h = _harness();
      await h.runAndFinish();
      final distance = h.vm.distanceKm;
      final pending = h.vm.pendingActivity!.distanceKm;
      expect(distance, greaterThan(0));

      await h.walk(30); // the GPS keeps "moving", nobody is listening any more

      expect(h.vm.distanceKm, distance);
      expect(h.vm.pendingActivity!.distanceKm, pending);
      expect(h.vm.phase, RunPhase.review);
    });

    test('works from a paused run too', () async {
      final h = _harness();
      await h.startRun();
      await h.walk(20);
      h.vm.pause();
      expect(h.vm.phase, RunPhase.paused);

      await h.vm.finish();

      expect(h.vm.phase, RunPhase.review);
      expect(h.vm.pendingActivity, isNotNull);
    });

    test('does nothing before the run has started', () async {
      final h = _harness();
      await h.vm.init();
      await h.vm.finish();
      expect(h.vm.phase, RunPhase.ready);
      expect(h.vm.pendingActivity, isNull);
    });
  });

  group('confirmSave', () {
    test('writes once and returns the saved activity', () async {
      final h = _harness();
      await h.runAndFinish();
      final reviewed = h.vm.pendingActivity!;

      final saved = await h.vm.confirmSave();

      expect(h.repo.saveCalls, 1);
      expect(saved, isNotNull);
      expect(saved!.id, 'saved-1');
      expect(saved.distanceKm, reviewed.distanceKm);
      expect(saved.durationSeconds, reviewed.durationSeconds);
      expect(h.vm.saveError, isNull);
    });

    test('a second call after a success writes nothing', () async {
      final h = _harness();
      await h.runAndFinish();
      expect(await h.vm.confirmSave(), isNotNull);

      expect(await h.vm.confirmSave(), isNull);
      expect(await h.vm.retrySave(), isNull);
      expect(h.repo.saveCalls, 1);
    });

    test('is refused in the wrong phase', () async {
      final h = _harness();
      expect(await h.vm.confirmSave(), isNull); // preparing
      await h.vm.init();
      expect(await h.vm.confirmSave(), isNull); // ready
      await h.startRun();
      expect(h.vm.phase, RunPhase.running);
      expect(await h.vm.confirmSave(), isNull); // running
      await h.walk(20);
      await h.vm.finish();
      h.vm.discard();
      expect(await h.vm.confirmSave(), isNull); // nothing left to save
      expect(h.repo.saveCalls, 0);
    });

    test('two calls in the same moment write only once', () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.gate = Completer<void>();

      final first = h.vm.confirmSave();
      final second = h.vm.confirmSave();
      expect(h.vm.phase, RunPhase.saving);
      expect(await second, isNull);

      h.repo.gate!.complete();
      expect(await first, isNotNull);
      expect(h.repo.saveCalls, 1);
    });

    test('confirmSave() and then retrySave() while saving write only once',
        () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.gate = Completer<void>();

      final first = h.vm.confirmSave();
      final retry = h.vm.retrySave();
      expect(await retry, isNull);
      expect(h.repo.saveCalls, 1);

      h.repo.gate!.complete();
      expect(await first, isNotNull);
      expect(h.repo.saveCalls, 1);
    });
  });

  group('a failed save', () {
    test('keeps the run, shows an error, and a retry writes it', () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.failWith =
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

      expect(await h.vm.confirmSave(), isNull);
      expect(h.vm.phase, RunPhase.saveFailed);
      expect(h.vm.saveError,
          'Could not save your run. Check your connection and try again.');
      expect(h.vm.pendingActivity, isNotNull);
      expect(h.repo.saveCalls, 1);

      h.repo.failWith = null;
      final saved = await h.vm.retrySave();

      expect(saved, isNotNull);
      expect(saved!.id, 'saved-2');
      expect(h.repo.saveCalls, 2);
      expect(h.vm.saveError, isNull);
    });

    test('can fail more than once and still be retried', () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.failWith = StateError('boom');

      expect(await h.vm.confirmSave(), isNull);
      expect(await h.vm.retrySave(), isNull);
      expect(h.vm.phase, RunPhase.saveFailed);
      expect(h.vm.pendingActivity, isNotNull);
      expect(h.repo.saveCalls, 2);
    });

    test('has a message for each kind of error', () async {
      final h = _harness();
      await h.runAndFinish();

      h.repo.failWith = FirebaseException(
          plugin: 'cloud_firestore', code: 'permission-denied');
      await h.vm.confirmSave();
      expect(h.vm.saveError, 'Not allowed to save. Log out and log in again.');

      h.repo.failWith = StateError('boom');
      await h.vm.retrySave();
      expect(h.vm.saveError, 'Something went wrong while saving.');
    });

    test('the run can still be discarded, and nothing more is written',
        () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.failWith = StateError('boom');
      await h.vm.confirmSave();

      h.vm.discard();

      expect(h.vm.pendingActivity, isNull);
      expect(h.repo.saveCalls, 1);
    });
  });

  group('discard', () {
    test('after finish() writes nothing', () async {
      final h = _harness();
      await h.runAndFinish();

      h.vm.discard();

      expect(h.repo.saveCalls, 0);
      expect(h.vm.pendingActivity, isNull);
    });

    test('is ignored while a save is in flight', () async {
      final h = _harness();
      await h.runAndFinish();
      h.repo.gate = Completer<void>();
      final saving = h.vm.confirmSave();

      h.vm.discard();
      expect(h.vm.pendingActivity, isNotNull);

      h.repo.gate!.complete();
      expect(await saving, isNotNull);
      expect(h.repo.saveCalls, 1);
    });

    test('still works while the run is going (too short, or leaving)',
        () async {
      final h = _harness();
      await h.startRun();
      await h.walk(2);

      h.vm.discard();

      expect(h.repo.saveCalls, 0);
      expect(h.vm.pendingActivity, isNull);
    });
  });
}
