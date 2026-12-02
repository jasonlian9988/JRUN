import 'dart:async';

import 'package:flutter/foundation.dart';
import '../domain/achievements.dart';
import '../domain/celebrations.dart';
import '../domain/personal_bests.dart';
import '../models/running_activity.dart';
import '../repositories/activity_repository.dart';
import 'profile_store.dart';

/// The newest runs read for achievements and personal bests. The finisher
/// badges and the records can only see these runs; the run-count badges use
/// the profile's lifetime counter instead.
const int achievementsRunLimit = 200;

/// Reads the newest runs of a user (ActivityRepository.watchActivities).
typedef ActivitiesWatcher = Stream<List<RunningActivity>> Function(
  String uid, {
  int limit,
});

enum AchievementsState { loading, ready, error }

/// Achievements and personal bests of the signed-in runner, derived in
/// memory from the newest [achievementsRunLimit] runs and the profile.
/// Nothing is stored.
///
/// Created by ProfileGate next to ProfileStore, so it is read once per
/// sign-in and follows new runs (the activity stream) and profile changes
/// (run counter, weekly goal).
class AchievementsViewModel extends ChangeNotifier {
  AchievementsViewModel({
    required this.store,
    ActivitiesWatcher? watch,
    DateTime Function()? clock,
  })  : _watch = watch ?? ActivityRepository().watchActivities,
        _clock = clock ?? DateTime.now {
    store.addListener(_onProfile);
    _recompute();
  }

  final ProfileStore store;
  final ActivitiesWatcher _watch;
  final DateTime Function() _clock;

  StreamSubscription<List<RunningActivity>>? _sub;
  List<RunningActivity> _runs = const [];
  AchievementsState _state = AchievementsState.loading;
  List<Achievement> _achievements = const [];
  PersonalBests _bests = PersonalBests.empty;
  bool _disposed = false;

  AchievementsState get state => _state;
  List<Achievement> get achievements => _achievements;
  PersonalBests get personalBests => _bests;
  int get unlockedCount => _achievements.where((a) => a.unlocked).length;

  /// The loaded runs (newest first), for the report and tests.
  int get loadedRunCount => _runs.length;

  void start() {
    _sub ??= _watch(store.profile.uid, limit: achievementsRunLimit).listen(
      _onRuns,
      onError: (Object _) {
        // Keep what is already shown; only a first load can fail visibly.
        if (_state != AchievementsState.ready) {
          _state = AchievementsState.error;
          _notify();
        }
      },
    );
  }

  /// "Try again" after a failed first load.
  void retry() {
    _sub?.cancel();
    _sub = null;
    _state = AchievementsState.loading;
    _notify();
    start();
  }

  void _onRuns(List<RunningActivity> runs) {
    _runs = runs;
    _state = AchievementsState.ready;
    _recompute();
    _notify();
  }

  void _onProfile() {
    _recompute();
    _notify();
  }

  ProgressInputs _inputs() {
    final p = store.profile;
    return ProgressInputs(
      runCount: p.runCount,
      runs: [for (final a in _runs) recordRunOf(a)],
      weeklyGoalKm: p.weeklyGoalKm,
    );
  }

  void _recompute() {
    final snapshot = progressFor(_inputs(), _clock());
    _achievements = snapshot.achievements;
    _bests = snapshot.bests;
  }

  /// What the next save is compared with, or null while the runs are not
  /// loaded (or the first load failed): then nothing is celebrated, because
  /// a badge the runner already has could look new.
  ProgressInputs? get celebrationBase =>
      _state == AchievementsState.ready ? _inputs() : null;

  /// Saves a run with [save] (RunViewModel.confirmSave) and returns the saved
  /// run with what it newly unlocked or broke.
  ///
  /// The "before" inputs are read first, then [save] is called exactly once,
  /// synchronously, so its own guard against a second tap works as before.
  /// A failed save (null) celebrates nothing; so does a missing "before" or
  /// any error while comparing, which never hides the saved run.
  Future<SavedRunResult> saveWithCelebrations(
    Future<RunningActivity?> Function() save,
  ) async {
    final before = celebrationBase;
    final saved = await save();
    if (saved == null) return const SavedRunResult(null);
    if (before == null) return SavedRunResult(saved);
    try {
      return SavedRunResult(
        saved,
        celebrationsForSavedRun(
          before: before,
          saved: recordRunOf(saved),
          now: _clock(),
        ),
      );
    } catch (e) {
      debugPrint('Celebrations skipped: $e');
      return SavedRunResult(saved);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    store.removeListener(_onProfile);
    _sub?.cancel();
    super.dispose();
  }
}

/// A save through [AchievementsViewModel.saveWithCelebrations].
class SavedRunResult {
  const SavedRunResult(this.activity, [this.celebrations = const []]);

  /// The saved run, null when the save failed or was refused.
  final RunningActivity? activity;

  /// What the run newly unlocked or broke (empty when nothing, or when it
  /// could not be worked out).
  final List<Celebration> celebrations;
}

/// What the records need from a saved run.
RecordRun recordRunOf(RunningActivity a) => RecordRun(
      id: a.id,
      startedAt: a.startedAt,
      distanceKm: a.distanceKm,
      durationSeconds: a.durationSeconds,
      splitSeconds: a.splitSeconds,
      maxGapSeconds: a.maxGapSeconds,
    );
