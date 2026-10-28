import '../domain/leaderboard_rules.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _dayMonth(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// "26 Oct - 1 Nov".
String weekRangeLabel(WeekInfo week) =>
    '${_dayMonth(week.start)} - ${_dayMonth(week.end)}';

/// "Resets in 5 days"; on Sunday (1 day left) "Resets tomorrow".
String resetLabel(int daysUntilReset) =>
    daysUntilReset <= 1 ? 'Resets tomorrow' : 'Resets in $daysUntilReset days';

/// "Mei Ling" -> "ML", "Aiman" -> "A", "" -> "?".
/// Uses the first two words, so a long name never gives three letters.
String initialsFor(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  String first(String w) => String.fromCharCode(w.runes.first).toUpperCase();
  return words.length == 1 ? first(words[0]) : first(words[0]) + first(words[1]);
}
