import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/home_stats.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/domain/progress_chart.dart';
import 'package:JRun/utils/home_format.dart';

void main() {
  test('homeDateLabel uses Malaysia time', () {
    // 29 Oct 2026 03:00 Malaysia = 28 Oct 19:00 UTC
    expect(homeDateLabel(DateTime.utc(2026, 10, 28, 19)), 'Thursday, 29 Oct');
    expect(homeDateLabel(DateTime.utc(2026, 11, 1, 15, 59)), 'Sunday, 1 Nov');
    expect(homeDateLabel(DateTime.utc(2026, 11, 1, 16)), 'Monday, 2 Nov');
  });

  test('streakUnit', () {
    expect(streakUnit(0), 'days');
    expect(streakUnit(1), 'day');
    expect(streakUnit(3), 'days');
  });

  group('predictionCaption', () {
    test('no data gives an empty caption', () {
      expect(
        predictionCaption(const PredictionOutcome(
            status: PredictionStatus.notEnoughData, validRunCount: 0)),
        '',
      );
    });

    test('personal names the number of runs', () {
      expect(
        predictionCaption(const PredictionOutcome(
            status: PredictionStatus.personal, validRunCount: 6)),
        'Personal estimate · based on 6 runs',
      );
    });

    test('general says how many more runs are needed', () {
      expect(
        predictionCaption(const PredictionOutcome(
            status: PredictionStatus.general, validRunCount: 1)),
        'General estimate · 4 more runs for a personal estimate',
      );
      expect(
        predictionCaption(const PredictionOutcome(
            status: PredictionStatus.general, validRunCount: 4)),
        'General estimate · 1 more run for a personal estimate',
      );
    });
  });

  test('shortDayLabel', () {
    expect(shortDayLabel(DateTime.utc(2026, 10, 28)), 'Wed 28 Oct');
    expect(shortDayLabel(DateTime.utc(2026, 11, 1)), 'Sun 1 Nov');
  });

  group('progressSummary', () {
    final now = DateTime.utc(2026, 10, 28, 4); // Wed 12:00 Malaysia
    final runs = [
      RunSummary(
          startedAt: DateTime.utc(2026, 10, 28, 0), distanceKm: 5, durationSeconds: 1500),
      RunSummary(
          startedAt: DateTime.utc(2026, 10, 27, 0), distanceKm: 5, durationSeconds: 1700),
    ];

    test('distance, runs and pace for the week', () {
      final s = buildProgress(runs, now, ProgressPeriod.week);
      expect(progressSummary(s, ProgressMetric.distance), 'This week \u00B7 10.0 km');
      expect(progressSummary(s, ProgressMetric.runs), 'This week \u00B7 2 runs');
      expect(progressSummary(s, ProgressMetric.pace),
          'This week \u00B7 avg 5\'20" /km');
    });

    test('month label and empty pace', () {
      final s = buildProgress(const [], now, ProgressPeriod.month);
      expect(progressSummary(s, ProgressMetric.pace),
          'Last 30 days \u00B7 no pace yet');
      expect(progressSummary(s, ProgressMetric.runs),
          'Last 30 days \u00B7 0 runs');
    });
  });

  group('weekly goal label', () {
    test('goalKmText drops a trailing .0', () {
      expect(goalKmText(20), '20');
      expect(goalKmText(12.5), '12.5');
      expect(goalKmText(200), '200');
    });

    test('shows progress towards the goal', () {
      expect(goalProgressLabel(12.4, 20), '12.4 / 20 km');
      expect(goalProgressLabel(0, 12.5), '0.0 / 12.5 km');
    });

    test('reached at exactly the goal and above it', () {
      expect(goalProgressLabel(20, 20), 'Goal reached');
      expect(goalProgressLabel(35.5, 20), 'Goal reached');
    });

    test('just below the goal never rounds up to the goal', () {
      expect(goalProgressLabel(19.96, 20), '19.9 / 20 km');
      expect(goalProgressLabel(19.99, 20), '19.9 / 20 km');
      expect(goalProgressLabel(19.94, 20), '19.9 / 20 km');
    });

    test('a bad week total counts as 0', () {
      expect(goalProgressLabel(double.nan, 20), '0.0 / 20 km');
      expect(goalProgressLabel(-1, 20), '0.0 / 20 km');
    });
  });
}
