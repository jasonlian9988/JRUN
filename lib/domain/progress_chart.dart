/// Data for the Home "Progress" chart (pure Dart, no Flutter).
///
/// Days are Malaysia calendar days (UTC+8). "Week" is the current Monday-first
/// week; "Month" is the last 30 days ending today (a rolling window, so the
/// chart is never nearly empty just after a month starts).
library;

import 'home_stats.dart';

enum ProgressPeriod { week, month }

enum ProgressMetric { distance, pace, runs }

const int monthWindowDays = 30;

class ChartBucket {
  const ChartBucket({
    required this.date,
    required this.label,
    this.km = 0,
    this.runs = 0,
    this.seconds = 0,
  });

  /// The Malaysia calendar date of this bucket, as UTC midnight.
  final DateTime date;

  /// Short x-axis label ("M", "T", ... or the day of the month).
  final String label;

  final double km;
  final int runs;

  /// Moving time in seconds.
  final int seconds;

  /// Seconds per km for this day (all runs of the day together), or null.
  double? get paceSecPerKm => km > 0 && seconds > 0 ? seconds / km : null;

  /// The number to draw for [metric]; null means "nothing to draw".
  double? valueFor(ProgressMetric metric) {
    switch (metric) {
      case ProgressMetric.distance:
        return km;
      case ProgressMetric.runs:
        return runs.toDouble();
      case ProgressMetric.pace:
        return paceSecPerKm;
    }
  }
}

class ProgressSeries {
  const ProgressSeries({
    required this.period,
    required this.buckets,
    required this.todayIndex,
  });

  final ProgressPeriod period;
  final List<ChartBucket> buckets;

  /// Index of today's bucket (the last one for the month window).
  final int todayIndex;

  double get totalKm => buckets.fold(0.0, (s, b) => s + b.km);
  int get totalRuns => buckets.fold(0, (s, b) => s + b.runs);
  int get totalSeconds => buckets.fold(0, (s, b) => s + b.seconds);

  /// Seconds per km over the whole period, or null without distance.
  double? get avgPaceSecPerKm =>
      totalKm > 0 && totalSeconds > 0 ? totalSeconds / totalKm : null;

  bool get isEmpty => totalRuns == 0;
}

ProgressSeries buildProgress(
  Iterable<RunSummary> runs,
  DateTime now,
  ProgressPeriod period,
) {
  final today = _dayNumber(now);
  final isWeek = period == ProgressPeriod.week;
  final count = isWeek ? 7 : monthWindowDays;
  final first = isWeek ? today - todayWeekdayIndex(now) : today - (count - 1);

  final km = List<double>.filled(count, 0);
  final runCount = List<int>.filled(count, 0);
  final seconds = List<int>.filled(count, 0);
  for (final r in runs) {
    if (!r.distanceKm.isFinite || r.distanceKm <= 0) continue;
    final i = _dayNumber(r.startedAt) - first;
    if (i < 0 || i >= count) continue;
    km[i] += r.distanceKm;
    runCount[i] += 1;
    seconds[i] += r.durationSeconds < 0 ? 0 : r.durationSeconds;
  }

  const weekInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  final buckets = [
    for (var i = 0; i < count; i++)
      ChartBucket(
        date: _dateOf(first + i),
        label: isWeek ? weekInitials[i] : '${_dateOf(first + i).day}',
        km: km[i],
        runs: runCount[i],
        seconds: seconds[i],
      ),
  ];
  return ProgressSeries(
    period: period,
    buckets: buckets,
    todayIndex: today - first,
  );
}

int _dayNumber(DateTime moment) {
  final my = moment.toUtc().add(const Duration(hours: 8));
  return DateTime.utc(my.year, my.month, my.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}

DateTime _dateOf(int dayNumber) => DateTime.fromMillisecondsSinceEpoch(
    dayNumber * Duration.millisecondsPerDay,
    isUtc: true);

// --- Axis helpers -------------------------------------------------------------

/// A "round" upper bound for a bar axis: 1, 2, 5 or 10 times a power of ten.
/// 4.3 -> 5, 6.2 -> 10, 18 -> 20, 1.8 -> 2. Zero or less gives 1.
double niceAxisMax(double value) {
  if (!value.isFinite || value <= 0) return 1;
  var magnitude = 1.0;
  while (value / magnitude > 10) {
    magnitude *= 10;
  }
  while (value / magnitude <= 1 && magnitude > 1e-6) {
    magnitude /= 10;
  }
  final n = value / magnitude;
  final nice = n <= 1 ? 1 : (n <= 2 ? 2 : (n <= 5 ? 5 : 10));
  return nice * magnitude;
}

/// Upper bound for the "runs" axis: even, at least 2, so the middle gridline
/// is a whole number.
double runsAxisMax(int maxRuns) {
  final m = maxRuns < 2 ? 2 : maxRuns;
  return m.isEven ? m.toDouble() : (m + 1).toDouble();
}

/// Y range for the pace line (seconds per km), in steps of 30 or 60 s.
({double min, double max, double step}) paceAxis(double lo, double hi) {
  final range = hi - lo;
  final step = range <= 120 ? 30.0 : 60.0;
  var min = ((lo - step / 2) / step).floorToDouble() * step;
  if (min < 0) min = 0;
  var max = ((hi + step / 2) / step).ceilToDouble() * step;
  if (max - min < step * 2) max = min + step * 2;
  return (min: min, max: max, step: step);
}
