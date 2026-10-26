import 'dart:math' as math;

const double _earthRadiusM = 6371000.0;

/// Great-circle distance between two points, in metres.
double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
  double rad(double d) => d * math.pi / 180.0;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * _earthRadiusM * math.asin(math.sqrt(a));
}

/// ISO week id such as "2026-W43", computed in Malaysia time (UTC+8).
/// Weeks start on Monday, matching the leaderboard definition.
String weekIdFor(DateTime moment) {
  final my = moment.toUtc().add(const Duration(hours: 8));
  final date = DateTime.utc(my.year, my.month, my.day);
  // The ISO week belongs to the year of its Thursday.
  final thursday = date.add(Duration(days: 4 - date.weekday));
  final jan1 = DateTime.utc(thursday.year, 1, 1);
  final week = (thursday.difference(jan1).inDays ~/ 7) + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}
