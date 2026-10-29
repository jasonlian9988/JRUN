import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/home_stats.dart';
import 'package:JRun/domain/progress_chart.dart';

DateTime my(int y, int m, int d, [int h = 12, int min = 0]) =>
    DateTime.utc(y, m, d, h, min).subtract(const Duration(hours: 8));

RunSummary run(DateTime at, double km, [int seconds = 1800]) =>
    RunSummary(startedAt: at, distanceKm: km, durationSeconds: seconds);

void main() {
  // Wednesday 28 Oct 2026, 12:00 Malaysia time.
  final now = my(2026, 10, 28);

  group('buildProgress: week', () {
    test('seven buckets, Monday first, today marked', () {
      final s = buildProgress(const [], now, ProgressPeriod.week);
      expect(s.buckets.length, 7);
      expect(s.buckets.map((b) => b.label).join(), 'MTWTFSS');
      expect(s.todayIndex, 2);
      expect(s.buckets.first.date, DateTime.utc(2026, 10, 26));
      expect(s.buckets.last.date, DateTime.utc(2026, 11, 1));
      expect(s.isEmpty, isTrue);
      expect(s.avgPaceSecPerKm, isNull);
    });

    test('sums runs of one day and ignores other weeks', () {
      final s = buildProgress([
        run(my(2026, 10, 26, 6), 4.2, 1300),
        run(my(2026, 10, 28, 6), 3, 900),
        run(my(2026, 10, 28, 18), 2.5, 800),
        run(my(2026, 10, 24, 7), 8), // last Saturday
        run(my(2026, 11, 2, 7), 6), // next Monday
      ], now, ProgressPeriod.week);

      expect(s.buckets[0].km, closeTo(4.2, 1e-9));
      expect(s.buckets[2].km, closeTo(5.5, 1e-9));
      expect(s.buckets[2].runs, 2);
      expect(s.buckets[2].seconds, 1700);
      expect(s.totalRuns, 3);
      expect(s.totalKm, closeTo(9.7, 1e-9));
      expect(s.totalKm, closeTo(weekStatsFor([
        run(my(2026, 10, 26, 6), 4.2, 1300),
        run(my(2026, 10, 28, 6), 3, 900),
        run(my(2026, 10, 28, 18), 2.5, 800),
      ], now).totalKm, 1e-9));
    });

    test('day boundaries follow Malaysia time', () {
      final s = buildProgress([
        run(my(2026, 10, 25, 23, 59), 3), // Sunday night: last week
        run(my(2026, 10, 26, 0, 0), 4), // Monday 00:00
        run(my(2026, 11, 1, 23, 59), 5), // Sunday night
      ], now, ProgressPeriod.week);
      expect(s.buckets[0].km, 4);
      expect(s.buckets[6].km, 5);
      expect(s.totalRuns, 2);
    });

    test('pace of a day is total time over total distance', () {
      final s = buildProgress([
        run(my(2026, 10, 28, 6), 5, 1500), // 5:00 /km
        run(my(2026, 10, 28, 18), 5, 1700), // 5:40 /km
      ], now, ProgressPeriod.week);
      expect(s.buckets[2].paceSecPerKm, closeTo(320, 1e-9));
      expect(s.buckets[0].paceSecPerKm, isNull);
      expect(s.avgPaceSecPerKm, closeTo(320, 1e-9));
    });

    test('valueFor picks the right number', () {
      final b = ChartBucket(
          date: DateTime.utc(2026, 10, 28), label: 'W', km: 5, runs: 2, seconds: 1500);
      expect(b.valueFor(ProgressMetric.distance), 5);
      expect(b.valueFor(ProgressMetric.runs), 2);
      expect(b.valueFor(ProgressMetric.pace), 300);
      expect(ChartBucket(date: DateTime.utc(2026, 10, 28), label: 'W')
          .valueFor(ProgressMetric.pace), isNull);
    });

    test('ignores runs without a positive finite distance', () {
      final s = buildProgress([
        run(my(2026, 10, 28), 0),
        run(my(2026, 10, 28), double.nan),
        run(my(2026, 10, 28), -1),
      ], now, ProgressPeriod.week);
      expect(s.isEmpty, isTrue);
    });
  });

  group('buildProgress: month (last 30 days)', () {
    test('30 buckets ending today', () {
      final s = buildProgress(const [], now, ProgressPeriod.month);
      expect(s.buckets.length, monthWindowDays);
      expect(s.todayIndex, 29);
      expect(s.buckets.last.date, DateTime.utc(2026, 10, 28));
      expect(s.buckets.first.date, DateTime.utc(2026, 9, 29));
      expect(s.buckets.last.label, '28');
      expect(s.buckets.first.label, '29');
    });

    test('keeps the first and last day of the window, drops the rest', () {
      final s = buildProgress([
        run(my(2026, 9, 29, 7), 2), // 29 days ago: inside
        run(my(2026, 9, 28, 7), 9), // 30 days ago: outside
        run(my(2026, 10, 28, 7), 3), // today
        run(my(2026, 10, 29, 7), 6), // tomorrow: outside
      ], now, ProgressPeriod.month);
      expect(s.buckets.first.km, 2);
      expect(s.buckets.last.km, 3);
      expect(s.totalRuns, 2);
    });

    test('a month window early in a calendar month is not empty', () {
      final early = my(2026, 11, 2, 9);
      final s = buildProgress([
        run(my(2026, 10, 20, 6), 5),
        run(my(2026, 11, 1, 6), 4),
      ], early, ProgressPeriod.month);
      expect(s.totalRuns, 2);
    });
  });

  group('axis helpers', () {
    test('niceAxisMax', () {
      expect(niceAxisMax(0), 1);
      expect(niceAxisMax(-3), 1);
      expect(niceAxisMax(0.4), 0.5);
      expect(niceAxisMax(1.8), 2);
      expect(niceAxisMax(4.3), 5);
      expect(niceAxisMax(5), 5);
      expect(niceAxisMax(6.2), 10);
      expect(niceAxisMax(10), 10);
      expect(niceAxisMax(18), 20);
      expect(niceAxisMax(42), 50);
      expect(niceAxisMax(120), 200);
    });

    test('niceAxisMax is never below the value', () {
      for (final v in [0.3, 1.0, 1.01, 2.0, 2.01, 4.99, 5.01, 9.99, 10.01, 77.0]) {
        expect(niceAxisMax(v), greaterThanOrEqualTo(v));
      }
    });

    test('runsAxisMax is even and at least 2', () {
      expect(runsAxisMax(0), 2);
      expect(runsAxisMax(1), 2);
      expect(runsAxisMax(2), 2);
      expect(runsAxisMax(3), 4);
      expect(runsAxisMax(4), 4);
      expect(runsAxisMax(7), 8);
    });

    test('paceAxis covers the data with at least two steps', () {
      final a = paceAxis(348, 348); // 5:48 only
      expect(a.step, 30);
      expect(a.min, 330);
      expect(a.max, 390);

      final b = paceAxis(300, 420); // 5:00 - 7:00
      expect(b.step, 30);
      expect(b.min, lessThanOrEqualTo(300));
      expect(b.max, greaterThanOrEqualTo(420));

      final c = paceAxis(240, 480); // wide range -> 60 s steps
      expect(c.step, 60);
      expect(c.min, lessThanOrEqualTo(240));
      expect(c.max, greaterThanOrEqualTo(480));
    });

    test('paceAxis never goes below zero', () {
      expect(paceAxis(10, 20).min, 0);
    });
  });
}
