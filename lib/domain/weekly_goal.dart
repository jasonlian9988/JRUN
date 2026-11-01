/// Optional personal weekly distance goal (pure Dart, no Flutter).
///
/// Stored as `users/{uid}.weeklyGoalKm`. Absent = no goal.
library;

const double minWeeklyGoalKm = 1.0;
const double maxWeeklyGoalKm = 200.0;

/// Result of reading the text typed into the goal field.
sealed class WeeklyGoalInput {
  const WeeklyGoalInput();
}

/// Empty (or only spaces): remove the goal.
class WeeklyGoalCleared extends WeeklyGoalInput {
  const WeeklyGoalCleared();
}

class WeeklyGoalValid extends WeeklyGoalInput {
  const WeeklyGoalValid(this.km);
  final double km;
}

class WeeklyGoalInvalid extends WeeklyGoalInput {
  const WeeklyGoalInvalid(this.message);
  final String message;
}

const _notANumber = 'Enter a number like 20 or 12.5';

// Digits, optionally one dot and digits. No sign, exponent, comma or spaces
// inside the number.
final RegExp _numberPattern = RegExp(r'^[0-9]+(\.[0-9]+)?$');

/// Reads the goal field. Dot is the only decimal separator, at most one
/// decimal place, value in [minWeeklyGoalKm, maxWeeklyGoalKm].
WeeklyGoalInput parseWeeklyGoal(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return const WeeklyGoalCleared();

  if (s.contains(',')) return const WeeklyGoalInvalid('Use a dot, like 12.5');
  if (!_numberPattern.hasMatch(s)) return const WeeklyGoalInvalid(_notANumber);

  final dot = s.indexOf('.');
  if (dot != -1 && s.length - dot - 1 > 1) {
    return const WeeklyGoalInvalid('Use at most one decimal place');
  }

  final km = double.parse(s);
  if (km < minWeeklyGoalKm) {
    return WeeklyGoalInvalid('Minimum is ${minWeeklyGoalKm.toInt()} km');
  }
  if (km > maxWeeklyGoalKm) {
    return WeeklyGoalInvalid('Maximum is ${maxWeeklyGoalKm.toInt()} km');
  }
  return WeeklyGoalValid(km);
}

/// A stored value is only trusted when it is a usable goal.
bool isUsableWeeklyGoal(double km) => km > 0 && km <= maxWeeklyGoalKm;

class GoalProgress {
  const GoalProgress({
    required this.fraction,
    required this.reached,
    required this.remainingKm,
  });

  /// 0..1, for the progress bar.
  final double fraction;
  final bool reached;

  /// Never negative.
  final double remainingKm;
}

/// How far [weekKm] is towards [goalKm]. A negative or NaN week total counts
/// as 0; a goal that is not a positive finite number gives "no progress".
GoalProgress goalProgress(double weekKm, double goalKm) {
  final week = (weekKm.isFinite && weekKm > 0) ? weekKm : 0.0;
  if (!goalKm.isFinite || goalKm <= 0) {
    return const GoalProgress(fraction: 0, reached: false, remainingKm: 0);
  }
  final fraction = (week / goalKm).clamp(0.0, 1.0).toDouble();
  final remaining = goalKm - week;
  return GoalProgress(
    fraction: fraction,
    reached: week >= goalKm,
    remainingKm: remaining > 0 ? remaining : 0,
  );
}
