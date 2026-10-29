import '../domain/prediction.dart';

const _weekdaysLong = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Thursday, 29 Oct" in Malaysia time.
String homeDateLabel(DateTime now) {
  final my = now.toUtc().add(const Duration(hours: 8));
  return '${_weekdaysLong[my.weekday - 1]}, ${my.day} ${_months[my.month - 1]}';
}

/// "1 day", "3 days".
String streakLabel(int days) => days == 1 ? '1 day' : '$days days';

/// Small line under the prediction times. Empty when there is no estimate.
String predictionCaption(PredictionOutcome outcome) {
  switch (outcome.status) {
    case PredictionStatus.notEnoughData:
      return '';
    case PredictionStatus.personal:
      return 'Personal estimate · based on ${outcome.validRunCount} runs';
    case PredictionStatus.general:
      final more = minRunsForPersonal - outcome.validRunCount;
      final runs = more == 1 ? '1 more run' : '$more more runs';
      return 'General estimate · $runs for a personal estimate';
  }
}
