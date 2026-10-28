/// Weekly leaderboard rules (pure Dart, no Flutter).
library;

import '../models/leaderboard_entry.dart';
import 'geo_utils.dart';

/// How many runners are shown (and read) per week.
const int leaderboardLimit = 50;

/// An entry with its place in the ranking.
class RankedEntry {
  const RankedEntry(this.rank, this.entry);

  final int rank;
  final LeaderboardEntry entry;

  String get uid => entry.uid;
  String get displayName => entry.displayName;
  double get totalDistanceKm => entry.totalDistanceKm;
}

/// The signed-in runner's own result for the week.
class OwnStanding {
  const OwnStanding({
    required this.entry,
    required this.rank,
    required this.inTopList,
  });

  final LeaderboardEntry entry;

  /// Null when the rank could not be worked out (for example offline: the
  /// count query needs the server).
  final int? rank;

  /// True when the runner is one of the rows already shown in the list.
  final bool inTopList;
}

/// Sorts by distance (most first), drops entries without a positive finite
/// total and gives each a rank. Equal totals share a rank ("1, 2, 2, 4").
/// Equal totals are ordered by name then uid so the list does not jump
/// around between reads. At most [limit] entries are returned.
List<RankedEntry> rankEntries(
  Iterable<LeaderboardEntry> entries, {
  int limit = leaderboardLimit,
}) {
  final valid = entries
      .where((e) => e.totalDistanceKm.isFinite && e.totalDistanceKm > 0)
      .toList();
  valid.sort((a, b) {
    final byDistance = b.totalDistanceKm.compareTo(a.totalDistanceKm);
    if (byDistance != 0) return byDistance;
    final byName =
        a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    if (byName != 0) return byName;
    return a.uid.compareTo(b.uid);
  });

  final ranked = <RankedEntry>[];
  var rank = 0;
  double? previous;
  for (var i = 0; i < valid.length && ranked.length < limit; i++) {
    final e = valid[i];
    if (previous == null || e.totalDistanceKm != previous) rank = i + 1;
    previous = e.totalDistanceKm;
    ranked.add(RankedEntry(rank, e));
  }
  return ranked;
}

/// Rank of a runner when [countAhead] runners have a strictly larger total.
int rankFromCountAhead(int countAhead) => (countAhead < 0 ? 0 : countAhead) + 1;

/// The ISO week (Monday to Sunday, Malaysia time) that contains "now".
class WeekInfo {
  const WeekInfo({
    required this.id,
    required this.start,
    required this.end,
    required this.daysUntilReset,
  });

  /// "2026-W44" (same format as `RunningActivity.weekId`).
  final String id;

  /// Monday and Sunday as calendar dates (UTC midnight; only y/m/d matter).
  final DateTime start;
  final DateTime end;

  /// Days until the next Monday 00:00 Malaysia time: 1 (Sunday) .. 7 (Monday).
  final int daysUntilReset;
}

WeekInfo weekInfoFor(DateTime now) {
  final my = now.toUtc().add(const Duration(hours: 8));
  final today = DateTime.utc(my.year, my.month, my.day);
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final sunday = monday.add(const Duration(days: 6));
  return WeekInfo(
    id: weekIdFor(now),
    start: monday,
    end: sunday,
    daysUntilReset: 7 - (today.weekday - 1),
  );
}
