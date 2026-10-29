import 'dart:async';

import 'package:flutter/foundation.dart';
import '../domain/home_stats.dart';
import '../domain/leaderboard_rules.dart' show WeekInfo, weekInfoFor;
import '../domain/prediction.dart';
import '../domain/progress_chart.dart';
import '../models/running_activity.dart';
import '../repositories/home_repository.dart';

/// Only runs of the last [homeWindowDays] days are loaded for Home. The same
/// runs feed the statistics, the streak and the prediction.
const int homeWindowDays = 60;
const int homeRunLimit = 60;
const int recentRunsShown = 3;

enum HomeStatus { loading, ready, error }

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this.uid,
    HomeSource? source,
    DateTime Function()? clock,
  })  : _source = source ?? HomeRepository(),
        _clock = clock ?? DateTime.now {
    _now = _clock();
    _week = weekInfoFor(_now);
    _progress = buildProgress(const [], _now, _period);
  }

  final String uid;
  final HomeSource _source;
  final DateTime Function() _clock;

  StreamSubscription<List<RunningActivity>>? _sub;
  bool _disposed = false;

  HomeStatus _status = HomeStatus.loading;
  List<RunningActivity> _activities = const [];
  late DateTime _now;
  late WeekInfo _week;

  WeekStats _weekStats =
      const WeekStats(totalKm: 0, runCount: 0, totalSeconds: 0);
  StreakInfo _streak = const StreakInfo(days: 0, ranToday: false);
  List<double> _weekDaily = List<double>.filled(7, 0);
  PredictionOutcome _prediction = const PredictionOutcome(
      status: PredictionStatus.notEnoughData, validRunCount: 0);
  List<RunningActivity> _recent = const [];
  ProgressPeriod _period = ProgressPeriod.week;
  ProgressMetric _metric = ProgressMetric.distance;
  late ProgressSeries _progress;

  HomeStatus get status => _status;
  DateTime get now => _now;
  WeekInfo get week => _week;
  WeekStats get weekStats => _weekStats;
  StreakInfo get streak => _streak;

  /// Distance per day, Monday first (7 values).
  List<double> get weekDaily => _weekDaily;
  int get todayIndex => todayWeekdayIndex(_now);
  PredictionOutcome get prediction => _prediction;

  /// The newest [recentRunsShown] runs.
  List<RunningActivity> get recent => _recent;

  /// True once the runner has at least one run in the loaded window.
  bool get hasRuns => _activities.isNotEmpty;

  ProgressPeriod get period => _period;
  ProgressMetric get metric => _metric;

  /// Buckets for the chart under "Progress" (period applied).
  ProgressSeries get progress => _progress;

  void selectPeriod(ProgressPeriod p) {
    if (p == _period) return;
    _period = p;
    _recompute();
    _notify();
  }

  void selectMetric(ProgressMetric m) {
    if (m == _metric) return;
    _metric = m;
    _notify();
  }

  /// Starts (or restarts, after an error) listening to the runner's runs.
  void start() {
    _sub?.cancel();
    if (_activities.isEmpty) {
      _status = HomeStatus.loading;
      _notify();
    }
    final since = _clock().subtract(const Duration(days: homeWindowDays));
    _sub = _source
        .watchRecent(uid, since: since, limit: homeRunLimit)
        .listen(_onData, onError: _onError);
  }

  /// Call when the tab becomes visible: the day or the week may have changed
  /// while the app stayed open.
  void refreshClock() {
    if (_status != HomeStatus.ready) return;
    _recompute();
    _notify();
  }

  void _onData(List<RunningActivity> activities) {
    _activities = activities;
    _recompute();
    _status = HomeStatus.ready;
    _notify();
  }

  void _onError(Object error) {
    _status = HomeStatus.error;
    _notify();
  }

  void _recompute() {
    _now = _clock();
    _week = weekInfoFor(_now);

    final summaries = [
      for (final a in _activities)
        RunSummary(
          startedAt: a.startedAt,
          distanceKm: a.distanceKm,
          durationSeconds: a.durationSeconds,
        ),
    ];
    _weekStats = weekStatsFor(summaries, _now);
    _streak = dailyStreak(summaries, _now);
    _weekDaily = weekDailyKm(summaries, _now);
    _progress = buildProgress(summaries, _now, _period);

    _prediction = predictRaces([
      for (final a in _activities)
        PredictionRun(
            distanceKm: a.distanceKm, durationSeconds: a.durationSeconds),
    ]);

    final newestFirst = [..._activities]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _recent = newestFirst.take(recentRunsShown).toList();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
