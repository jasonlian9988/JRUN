/// Data for the Home "Progress" chart (pure Dart, no Flutter).
///
/// Days are Malaysia calendar days (UTC+8). "Week" is the current Monday-first
/// week; "Month" is the last 30 days ending today (a rolling window, so the
/// chart is never nearly empty just after a month starts).
library;

import 'home_stats.dart';
import 'prediction.dart' show maxValidPaceSecPerKm, minValidPaceSecPerKm;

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

/// A "round" upper bound for the distance axis: 1, 2, 3, 4, 5, 6, 8 or 10
/// times a power of ten, and never less than 1 (km).
/// 1.8 -> 2, 4.3 -> 5, 5.27 -> 6, 6.2 -> 8, 18 -> 20, 0.4 -> 1.
///
/// The chart labels 0, half the value and the value, so every step has a half
/// with at most one decimal (1.5, 2.5, 15 ...). The steps 3, 4, 6 and 8 keep
/// the longest bar above half the height (with 1, 2, 5, 10 a 5.27 km day
/// had a 10 km axis). Below 1 km the axis stays at 1 km: a smaller axis would
/// need labels such as 0.05 km, which the one-decimal labels cannot show.
double niceAxisMax(double value) {
  if (!value.isFinite || value <= 1) return 1;
  var magnitude = 1.0;
  while (value / magnitude > 10) {
    magnitude *= 10;
  }
  final n = value / magnitude; // 1 < n <= 10
  for (final step in const [2, 3, 4, 5, 6, 8]) {
    if (n <= step) return step * magnitude;
  }
  return 10 * magnitude;
}

/// Upper bound for the "runs" axis: even, at least 2, so the middle gridline
/// is a whole number.
double runsAxisMax(int maxRuns) {
  final m = maxRuns < 2 ? 2 : maxRuns;
  return m.isEven ? m.toDouble() : (m + 1).toDouble();
}

/// The pace axis never has more intervals than this (so at most 7 labels),
/// which keeps its labels apart in the 190 px chart.
const int maxPaceAxisIntervals = 6;

/// Steps the pace axis may use, in seconds per km: 30 s, then 1, 2, 5, 10,
/// 15, 30 and 60 minutes. A range that needs more doubles the last one.
const List<double> _paceAxisSteps = [30, 60, 120, 300, 600, 900, 1800, 3600];

/// Y range for the pace line (seconds per km) that covers [lo] .. [hi].
///
/// The step is 30 s for a range of up to two minutes and 60 s above that, and
/// it grows until the axis has at most [maxPaceAxisIntervals] intervals. (With
/// a fixed 60 s step one day at 38:58 per km gave 36 labels on top of each
/// other.)
({double min, double max, double step}) paceAxis(double lo, double hi) {
  if (!lo.isFinite || !hi.isFinite || hi < lo) {
    return (min: 0, max: 60, step: 30);
  }
  var index = hi - lo <= 120 ? 0 : 1;
  var step = _paceAxisSteps[index];
  while (true) {
    // Room above and below the data: half a step, but at most 30 s, so that
    // a large step does not add an empty band.
    final pad = step / 2 > 30 ? 30.0 : step / 2;
    var min = ((lo - pad) / step).floorToDouble() * step;
    if (min < 0) min = 0;
    var max = ((hi + pad) / step).ceilToDouble() * step;
    if (max - min < step * 2) max = min + step * 2;
    if ((max - min) / step <= maxPaceAxisIntervals) {
      return (min: min, max: max, step: step);
    }
    index++;
    step = index < _paceAxisSteps.length ? _paceAxisSteps[index] : step * 2;
  }
}

/// Y range for the pace line, from the paces of the days that have one.
///
/// One day far away from a running pace (a walk, a 100 m test, a GPS error)
/// must not press every other day into a flat line. So when at least one pace
/// is inside the window that the prediction calls a valid run
/// ([minValidPaceSecPerKm] .. [maxValidPaceSecPerKm], 2:30 - 12:00 per km),
/// only those paces size the axis, and the chart draws a pace outside the
/// axis on its edge. Without any pace in the window every pace is covered.
({double min, double max, double step}) paceAxisFor(Iterable<double> paces) {
  final usable = [
    for (final p in paces)
      if (p.isFinite && p > 0) p,
  ];
  if (usable.isEmpty) return paceAxis(0, 0);
  final running = [
    for (final p in usable)
      if (p >= minValidPaceSecPerKm && p <= maxValidPaceSecPerKm) p,
  ];
  final basis = running.isEmpty ? usable : running;
  var lo = basis.first;
  var hi = basis.first;
  for (final p in basis) {
    if (p < lo) lo = p;
    if (p > hi) hi = p;
  }
  return paceAxis(lo, hi);
}

/// Width of one bar when [count] bars share a plot that is [plotWidth] wide.
///
/// On a phone this is the width the chart always had (5 px in the 30-day
/// chart, 14 px in the week). On a wider screen the bars grow with their slot
/// instead of staying hairlines: 45 % of a slot in the 30-day chart (at most
/// 14 px) and 30 % in the week (at most 32 px).
double progressBarWidth(double plotWidth, int count, ProgressPeriod period) {
  final month = period == ProgressPeriod.month;
  final min = month ? 5.0 : 14.0;
  final max = month ? 14.0 : 32.0;
  if (!plotWidth.isFinite || plotWidth <= 0 || count <= 0) return min;
  final width = plotWidth / count * (month ? 0.45 : 0.3);
  return width < min ? min : (width > max ? max : width);
}
