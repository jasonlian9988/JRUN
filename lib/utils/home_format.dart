import '../domain/prediction.dart';
import '../domain/progress_chart.dart';
import 'format.dart';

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

/// Unit shown after the streak number ("1 day", "3 days").
String streakUnit(int days) => days == 1 ? 'day' : 'days';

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

const _weekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Wed 28 Oct" for a calendar date given as UTC midnight.
String shortDayLabel(DateTime date) =>
    '${_weekdaysShort[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';

/// One line above the chart, e.g. "This week \u00B7 18.4 km".
String progressSummary(ProgressSeries series, ProgressMetric metric) {
  final period =
      series.period == ProgressPeriod.week ? 'This week' : 'Last 30 days';
  final String value;
  switch (metric) {
    case ProgressMetric.distance:
      value = '${series.totalKm.toStringAsFixed(1)} km';
    case ProgressMetric.runs:
      value = series.totalRuns == 1 ? '1 run' : '${series.totalRuns} runs';
    case ProgressMetric.pace:
      final pace = series.avgPaceSecPerKm;
      value = pace == null ? 'no pace yet' : 'avg ${formatPace(pace)} /km';
  }
  return '$period \u00B7 $value';
}
