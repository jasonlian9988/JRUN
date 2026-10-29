import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/utils/home_format.dart';

void main() {
  test('homeDateLabel uses Malaysia time', () {
    // 29 Oct 2026 03:00 Malaysia = 28 Oct 19:00 UTC
    expect(homeDateLabel(DateTime.utc(2026, 10, 28, 19)), 'Thursday, 29 Oct');
    expect(homeDateLabel(DateTime.utc(2026, 11, 1, 15, 59)), 'Sunday, 1 Nov');
    expect(homeDateLabel(DateTime.utc(2026, 11, 1, 16)), 'Monday, 2 Nov');
  });

  test('streakLabel', () {
    expect(streakLabel(0), '0 days');
    expect(streakLabel(1), '1 day');
    expect(streakLabel(3), '3 days');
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
}
