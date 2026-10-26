String _two(int n) => n.toString().padLeft(2, '0');

/// 1565 -> "26:05", 3909 -> "1:05:09".
String formatDuration(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(sec)}' : '${_two(m)}:${_two(sec)}';
}

/// 311 -> 5'11". Null or absurd values show "--".
String formatPace(double? secPerKm) {
  if (secPerKm == null ||
      secPerKm.isNaN ||
      secPerKm.isInfinite ||
      secPerKm <= 0) {
    return '--';
  }
  final total = secPerKm.round();
  if (total >= 99 * 60) return '--';
  return "${total ~/ 60}'${_two(total % 60)}\"";
}

String formatDistanceKm(double km) => km.toStringAsFixed(2);

String formatSpeedKmh(double? kmh) =>
    kmh == null || kmh.isNaN || kmh.isInfinite ? '--' : kmh.toStringAsFixed(1);

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Wed, 21 Oct - 16:30" in the phone's local time.
String formatHeaderDate(DateTime moment) {
  final l = moment.toLocal();
  return '${_weekdays[l.weekday - 1]}, ${l.day} ${_months[l.month - 1]}'
      ' \u2022 ${_two(l.hour)}:${_two(l.minute)}';
}

/// Display-only name derived from the start time (not stored).
String activityTitle(DateTime startedAt) {
  final h = startedAt.toLocal().hour;
  final part = h >= 5 && h < 12
      ? 'Morning'
      : h >= 12 && h < 17
          ? 'Afternoon'
          : h >= 17 && h < 21
              ? 'Evening'
              : 'Night';
  return '$part run';
}

/// 389 -> "6:29" (used in the splits table).
String formatSplitPace(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${_two(s % 60)}';
}
