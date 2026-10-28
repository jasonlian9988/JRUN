import '../domain/event_rules.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "2027-01-24" -> "Sun, 24 Jan 2027". Invalid keys are returned unchanged.
String formatEventDate(String key) {
  final d = parseDateKey(key);
  if (d == null) return key;
  return '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// "2027-01-24" -> "24 Jan 2027".
String formatShortEventDate(String key) {
  final d = parseDateKey(key);
  if (d == null) return key;
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// "2027-01-24" -> ("24", "JAN") for the date tile on the list.
(String, String) eventDayAndMonth(String key) {
  final d = parseDateKey(key);
  if (d == null) return ('--', '');
  return ('${d.day}', _months[d.month - 1].toUpperCase());
}

/// "2027-01-24" -> "SUN" (badge under the day number). Invalid -> "".
String eventWeekdayShort(String key) {
  final d = parseDateKey(key);
  return d == null ? '' : _weekdays[d.weekday - 1].toUpperCase();
}

/// "venue, city, state" without repeating a part that is already in the
/// text (venues often already contain the city or state).
String eventPlace(String venue, String city, String stateName) {
  final parts = <String>[];
  var joined = '';
  for (final raw in [venue, city, stateName]) {
    final p = raw.trim();
    if (p.isEmpty) continue;
    if (joined.toLowerCase().contains(p.toLowerCase())) continue;
    parts.add(p);
    joined = parts.join(', ');
  }
  return joined;
}

/// One line for the "Registration" row of a card or detail page.
String registrationSummary(RegistrationState state, String? deadline) {
  final d = isValidDateKey(deadline) ? formatShortEventDate(deadline!) : null;
  return switch (state) {
    RegistrationState.cancelled => 'This event has been cancelled',
    RegistrationState.closed =>
      d != null ? 'Closed (deadline was $d)' : 'Closed',
    RegistrationState.open =>
      d != null ? 'Open until $d' : 'Open. Check the official site',
  };
}

/// 10 -> "10 km", 42.195 -> "42.2 km", 21.0975 -> "21.1 km", null -> "Time-based".
String formatCategoryDistance(double? km) {
  if (km == null) return 'Time-based';
  if (km == km.roundToDouble()) return '${km.toInt()} km';
  return '${km.toStringAsFixed(1)} km';
}

String _num(double km) =>
    km == km.roundToDouble() ? '${km.toInt()}' : km.toStringAsFixed(1);

/// Short list-card summary, longest first:
/// [42.195, 21.0975, 10] -> "42.2 / 21.1 / 10 km";
/// [100, null, null] -> "100 km + timed"; [] -> "".
String categorySummary(Iterable<double?> distances) {
  final known = distances.whereType<double>().toSet().toList()
    ..sort((a, b) => b.compareTo(a));
  final timed = distances.any((d) => d == null);
  final parts = <String>[];
  if (known.isNotEmpty) parts.add('${known.map(_num).join(' / ')} km');
  if (timed) parts.add(known.isEmpty ? 'Timed race' : 'timed');
  return parts.join(' + ');
}
