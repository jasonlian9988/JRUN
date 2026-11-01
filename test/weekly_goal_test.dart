import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/weekly_goal.dart';

void main() {
  group('parseWeeklyGoal', () {
    void expectValid(String raw, double km) {
      final r = parseWeeklyGoal(raw);
      expect(r, isA<WeeklyGoalValid>(), reason: '"$raw"');
      expect((r as WeeklyGoalValid).km, km, reason: '"$raw"');
    }

    String? messageOf(String raw) {
      final r = parseWeeklyGoal(raw);
      return r is WeeklyGoalInvalid ? r.message : null;
    }

    test('empty or only spaces clears the goal', () {
      expect(parseWeeklyGoal(''), isA<WeeklyGoalCleared>());
      expect(parseWeeklyGoal('  '), isA<WeeklyGoalCleared>());
    });

    test('valid values', () {
      expectValid('1', 1);
      expectValid('20', 20);
      expectValid('12.5', 12.5);
      expectValid('200', 200);
      expectValid(' 20 ', 20); // trimmed
    });

    test('not a number', () {
      const generic = 'Enter a number like 20 or 12.5';
      expect(messageOf('abc'), generic);
      expect(messageOf('-5'), generic);
      expect(messageOf('1e2'), generic);
      expect(messageOf('1 2'), generic);
      expect(messageOf('12.'), generic);
      expect(messageOf('.5'), generic);
    });

    test('comma is not a decimal separator', () {
      expect(messageOf('12,5'), 'Use a dot, like 12.5');
    });

    test('at most one decimal place', () {
      expect(messageOf('12.34'), 'Use at most one decimal place');
      expect(messageOf('12.50'), 'Use at most one decimal place');
    });

    test('range', () {
      expect(messageOf('0'), 'Minimum is 1 km');
      expect(messageOf('0.9'), 'Minimum is 1 km');
      expect(messageOf('200.1'), 'Maximum is 200 km');
      expect(messageOf('99999999999999999999'), 'Maximum is 200 km');
    });
  });

  group('goalProgress', () {
    test('0 km', () {
      final p = goalProgress(0, 20);
      expect(p.fraction, 0);
      expect(p.reached, isFalse);
      expect(p.remainingKm, 20);
    });

    test('half way', () {
      final p = goalProgress(10, 20);
      expect(p.fraction, 0.5);
      expect(p.reached, isFalse);
      expect(p.remainingKm, 10);
    });

    test('exactly equal counts as reached', () {
      final p = goalProgress(20, 20);
      expect(p.fraction, 1);
      expect(p.reached, isTrue);
      expect(p.remainingKm, 0);
    });

    test('above the goal: fraction stays 1, nothing remaining', () {
      final p = goalProgress(35.5, 20);
      expect(p.fraction, 1);
      expect(p.reached, isTrue);
      expect(p.remainingKm, 0);
    });

    test('a goal of 0 or below is no goal', () {
      for (final goal in [0.0, -5.0, double.nan, double.infinity]) {
        final p = goalProgress(10, goal);
        expect(p.fraction, 0, reason: '$goal');
        expect(p.reached, isFalse, reason: '$goal');
        expect(p.remainingKm, 0, reason: '$goal');
      }
    });

    test('a NaN or negative week total counts as 0', () {
      for (final week in [double.nan, -3.0]) {
        final p = goalProgress(week, 20);
        expect(p.fraction, 0, reason: '$week');
        expect(p.reached, isFalse, reason: '$week');
        expect(p.remainingKm, 20, reason: '$week');
      }
    });
  });

  test('isUsableWeeklyGoal', () {
    expect(isUsableWeeklyGoal(0), isFalse);
    expect(isUsableWeeklyGoal(-1), isFalse);
    expect(isUsableWeeklyGoal(0.5), isTrue);
    expect(isUsableWeeklyGoal(200), isTrue);
    expect(isUsableWeeklyGoal(200.1), isFalse);
    expect(isUsableWeeklyGoal(double.nan), isFalse);
  });
}
