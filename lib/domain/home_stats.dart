/// Numbers for the Home statistics row (pure Dart, no Flutter).
///
/// "Week" and "day" always mean Malaysia time (UTC+8, weeks start on
/// Monday), the same as the leaderboard and `RunningActivity.weekId`.
library;

import 'geo_utils.dart';

/// A day counts toward the streak when the runs of that day add up to at
/// least this many km (a 30 m accidental recording must not extend it).
const double streakMinDayKm = 1.0;

/// What the statistics need from one finished run.
class RunSummary {
  const RunSummary({
    required this.startedAt,
    required this.distanceKm,
    required this.durationSeconds,
  });

  final DateTime startedAt;
  final double distanceKm;

  /// Moving time in seconds.
  final int durationSeconds;
}

bool _countable(RunSummary r) => r.distanceKm.isFinite && r.distanceKm > 0;

// --- This week ----------------------------------------------------------------

class WeekStats {
  const WeekStats({
    required this.totalKm,
    required this.runCount,
    required this.totalSeconds,
  });

  final double totalKm;
  final int runCount;
  final int totalSeconds;

  /// Seconds per km over the whole week (total time / total distance),
  /// or null when there is no distance yet.
  double? get avgPaceSecPerKm =>
      totalKm > 0 && totalSeconds > 0 ? totalSeconds / totalKm : null;
}

/// Totals of the runs that started in the same ISO week as [now].
WeekStats weekStatsFor(Iterable<RunSummary> runs, DateTime now) {
  final weekId = weekIdFor(now);
  var km = 0.0;
  var count = 0;
  var seconds = 0;
  for (final r in runs) {
    if (!_countable(r) || weekIdFor(r.startedAt) != weekId) continue;
    km += r.distanceKm;
    count += 1;
    seconds += r.durationSeconds < 0 ? 0 : r.durationSeconds;
  }
  return WeekStats(totalKm: km, runCount: count, totalSeconds: seconds);
}

// --- Seven-day strip --------------------------------------------------------

/// Index of "today" in the Monday-first week (0 = Monday ... 6 = Sunday).
int todayWeekdayIndex(DateTime now) =>
    now.toUtc().add(const Duration(hours: 8)).weekday - 1;

/// Distance per day of the week that contains [now], Monday first
/// (always 7 values; days without a run are 0).
List<double> weekDailyKm(Iterable<RunSummary> runs, DateTime now) {
  final weekId = weekIdFor(now);
  final km = List<double>.filled(7, 0);
  for (final r in runs) {
    if (!_countable(r) || weekIdFor(r.startedAt) != weekId) continue;
    km[todayWeekdayIndex(r.startedAt)] += r.distanceKm;
  }
  return km;
}

// --- Daily streak ---------------------------------------------------------------

class StreakInfo {
  const StreakInfo({required this.days, required this.ranToday});

  /// Consecutive days with a qualifying run.
  final int days;

  /// False means the runner can still extend the streak today.
  final bool ranToday;
}

/// Consecutive Malaysia calendar days with at least [streakMinDayKm] run,
/// ending today. If today has no run yet the streak is still alive when
/// yesterday had one (it only breaks once a whole day has passed). A streak
/// is only counted over the runs given, so load enough history.
StreakInfo dailyStreak(Iterable<RunSummary> runs, DateTime now) {
  final kmPerDay = <int, double>{};
  for (final r in runs) {
    if (!_countable(r)) continue;
    final day = _dayNumber(r.startedAt);
    kmPerDay[day] = (kmPerDay[day] ?? 0) + r.distanceKm;
  }
  final qualifying = {
    for (final e in kmPerDay.entries)
      if (e.value >= streakMinDayKm) e.key,
  };

  final today = _dayNumber(now);
  final ranToday = qualifying.contains(today);
  var cursor = ranToday ? today : today - 1;
  var days = 0;
  while (qualifying.contains(cursor)) {
    days += 1;
    cursor -= 1;
  }
  return StreakInfo(days: days, ranToday: ranToday);
}

/// Whole days since 1970-01-01 of the Malaysia calendar date of [moment].
int _dayNumber(DateTime moment) {
  final my = moment.toUtc().add(const Duration(hours: 8));
  return DateTime.utc(my.year, my.month, my.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}
