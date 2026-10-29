import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/home_stats.dart';

/// Malaysia wall-clock time -> the matching UTC instant.
DateTime my(int y, int m, int d, [int h = 12, int min = 0]) =>
    DateTime.utc(y, m, d, h, min).subtract(const Duration(hours: 8));

RunSummary run(DateTime at, double km, [int seconds = 1800]) =>
    RunSummary(startedAt: at, distanceKm: km, durationSeconds: seconds);

void main() {
  // Wednesday 28 Oct 2026, 12:00 Malaysia time (ISO week 2026-W44).
  final now = my(2026, 10, 28);

  group('weekStatsFor', () {
    test('no runs', () {
      final w = weekStatsFor(const [], now);
      expect(w.totalKm, 0);
      expect(w.runCount, 0);
      expect(w.avgPaceSecPerKm, isNull);
    });

    test('sums the runs of the current week only', () {
      final w = weekStatsFor([
        run(my(2026, 10, 26, 6), 5, 1600),
        run(my(2026, 10, 28, 7), 10, 3000),
        run(my(2026, 10, 20, 7), 8), // last week
      ], now);
      expect(w.totalKm, closeTo(15, 1e-9));
      expect(w.runCount, 2);
      expect(w.totalSeconds, 4600);
      expect(w.avgPaceSecPerKm, closeTo(4600 / 15, 1e-9));
    });

    test('week boundaries follow Malaysia time (Mon 00:00)', () {
      final w = weekStatsFor([
        run(my(2026, 10, 25, 23, 59), 3), // Sunday night: previous week
        run(my(2026, 10, 26, 0, 0), 4), // Monday 00:00: this week
        run(my(2026, 11, 1, 23, 59), 5), // Sunday night: this week
        run(my(2026, 11, 2, 0, 0), 6), // next Monday: next week
      ], now);
      expect(w.totalKm, closeTo(9, 1e-9));
      expect(w.runCount, 2);
    });

    test('ignores runs without a positive finite distance', () {
      final w = weekStatsFor([
        run(my(2026, 10, 27), 0),
        run(my(2026, 10, 27), -2),
        run(my(2026, 10, 27), double.nan),
        run(my(2026, 10, 27), 2),
      ], now);
      expect(w.runCount, 1);
      expect(w.totalKm, 2);
    });
  });

  group('dailyStreak', () {
    test('no runs', () {
      final s = dailyStreak(const [], now);
      expect(s.days, 0);
      expect(s.ranToday, isFalse);
    });

    test('run today only', () {
      final s = dailyStreak([run(my(2026, 10, 28, 6), 3)], now);
      expect(s.days, 1);
      expect(s.ranToday, isTrue);
    });

    test('three days in a row ending today', () {
      final s = dailyStreak([
        run(my(2026, 10, 26), 2),
        run(my(2026, 10, 27), 2),
        run(my(2026, 10, 28, 6), 2),
      ], now);
      expect(s.days, 3);
      expect(s.ranToday, isTrue);
    });

    test('streak stays alive when only today is missing', () {
      final s = dailyStreak([
        run(my(2026, 10, 26), 2),
        run(my(2026, 10, 27), 2),
      ], now);
      expect(s.days, 2);
      expect(s.ranToday, isFalse);
    });

    test('broken when yesterday is missing', () {
      final s = dailyStreak([
        run(my(2026, 10, 25), 2),
        run(my(2026, 10, 26), 2),
      ], now);
      expect(s.days, 0);
    });

    test('a gap ends the count', () {
      final s = dailyStreak([
        run(my(2026, 10, 24), 2),
        run(my(2026, 10, 26), 2), // 25th missing
        run(my(2026, 10, 27), 2),
        run(my(2026, 10, 28), 2),
      ], now);
      expect(s.days, 3);
    });

    test('several runs on one day count once, and their km add up', () {
      final s = dailyStreak([
        run(my(2026, 10, 27, 6), 0.6),
        run(my(2026, 10, 27, 18), 0.6), // 1.2 km that day: qualifies
        run(my(2026, 10, 28, 6), 2),
      ], now);
      expect(s.days, 2);
    });

    test('a day under the minimum distance does not count', () {
      final s = dailyStreak([
        run(my(2026, 10, 27), 0.4),
        run(my(2026, 10, 28), 3),
      ], now);
      expect(s.days, 1);
    });

    test('uses the Malaysia date: 00:30 on the 28th is the 28th', () {
      // 00:30 Malaysia = 16:30 UTC the day before.
      final s = dailyStreak([run(my(2026, 10, 28, 0, 30), 2)], now);
      expect(s.ranToday, isTrue);
      expect(s.days, 1);
    });

    test('23:30 on the 27th is still the 27th, not the 28th', () {
      final s = dailyStreak([run(my(2026, 10, 27, 23, 30), 2)], now);
      expect(s.ranToday, isFalse);
      expect(s.days, 1); // alive through yesterday
    });
  });

  group('weekDailyKm / todayWeekdayIndex', () {
    test('Monday is index 0, Sunday is 6', () {
      expect(todayWeekdayIndex(my(2026, 10, 26)), 0);
      expect(todayWeekdayIndex(my(2026, 10, 28)), 2);
      expect(todayWeekdayIndex(my(2026, 11, 1)), 6);
    });

    test('puts each run on its Malaysia weekday and adds runs of one day', () {
      final km = weekDailyKm([
        run(my(2026, 10, 26, 6), 4.2),
        run(my(2026, 10, 28, 6), 3),
        run(my(2026, 10, 28, 18), 2.5),
        run(my(2026, 10, 24, 7), 8), // Saturday of last week: ignored
      ], now);
      expect(km.length, 7);
      expect(km[0], closeTo(4.2, 1e-9));
      expect(km[2], closeTo(5.5, 1e-9));
      expect(km.where((v) => v == 0).length, 5);
    });

    test('00:30 Monday Malaysia time is Monday, not Sunday', () {
      final km = weekDailyKm([run(my(2026, 10, 26, 0, 30), 3)], now);
      expect(km[0], 3);
      expect(km[6], 0);
    });

    test('no runs gives seven zeros', () {
      expect(weekDailyKm(const [], now), List<double>.filled(7, 0));
    });
  });
}
