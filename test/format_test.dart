import 'package:JRun/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatDuration', () {
    test('minutes and seconds', () {
      expect(formatDuration(26 * 60 + 5), '26:05');
      expect(formatDuration(0), '00:00');
    });
    test('hours', () {
      expect(formatDuration(3600 + 5 * 60 + 9), '1:05:09');
    });
    test('negative is clamped to zero', () {
      expect(formatDuration(-4), '00:00');
    });
  });

  group('formatPace', () {
    test('formats seconds per km as m\'ss"', () {
      expect(formatPace(311), "5'11\"");
    });
    test('rounds and carries into the minute', () {
      expect(formatPace(359.6), "6'00\"");
    });
    test('unknown or absurd values show --', () {
      expect(formatPace(null), '--');
      expect(formatPace(0), '--');
      expect(formatPace(99 * 60.0), '--');
    });
  });

  test('formatDistanceKm uses two decimals', () {
    expect(formatDistanceKm(4.2849), '4.28');
    expect(formatDistanceKm(0), '0.00');
  });

  group('activityTitle', () {
    test('uses the time of day', () {
      expect(activityTitle(DateTime(2026, 10, 21, 6)), 'Morning run');
      expect(activityTitle(DateTime(2026, 10, 21, 14)), 'Afternoon run');
      expect(activityTitle(DateTime(2026, 10, 21, 19)), 'Evening run');
      expect(activityTitle(DateTime(2026, 10, 21, 23)), 'Night run');
      expect(activityTitle(DateTime(2026, 10, 21, 3)), 'Night run');
    });
  });

  test('formatHeaderDate', () {
    expect(formatHeaderDate(DateTime(2026, 10, 21, 16, 30)),
        'Wed, 21 Oct \u2022 16:30');
  });

  test('formatSplitPace uses m:ss', () {
    expect(formatSplitPace(389), '6:29');
    expect(formatSplitPace(386), '6:26');
    expect(formatSplitPace(59), '0:59');
    expect(formatSplitPace(600), '10:00');
  });
}
