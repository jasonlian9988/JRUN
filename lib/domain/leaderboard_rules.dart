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

// --- Medals ----------------------------------------------------------------------

enum RankMedal { gold, silver, bronze }

/// Medal for a rank VALUE (not a list position): ties share a rank, so
/// 1, 2, 3, 3, 5 gives two bronze medals and none for the fifth row.
/// Ranks above 3, zero and negative ranks get no medal.
RankMedal? medalForRank(int rank) => switch (rank) {
      1 => RankMedal.gold,
      2 => RankMedal.silver,
      3 => RankMedal.bronze,
      _ => null,
    };

// --- Proportional bar ----------------------------------------------------------

/// Width of a row's bar as a share of the rank-1 total, clamped to 0..1.
/// Null (draw no bar at all) when the leader's total is not a positive finite
/// number, because then there is nothing to compare with. A bad total of the
/// row itself (NaN, negative) gives an empty bar.
double? rankBarFraction(double totalKm, double leaderTotalKm) {
  if (!leaderTotalKm.isFinite || leaderTotalKm <= 0) return null;
  if (!totalKm.isFinite || totalKm <= 0) return 0;
  final f = totalKm / leaderTotalKm;
  return f > 1 ? 1 : f;
}

// --- Distance to the next rank ------------------------------------------------

/// What the signed-in runner could aim for next (one small line on screen).
/// Distances are exact here; the screen rounds them up to 0.1 km.
sealed class NextTarget {
  const NextTarget();
}

/// Rank 1. [leadKm] = my total minus the nearest strictly smaller total in
/// the top list; null when nobody is below me in the list.
class Leading extends NextTarget {
  const Leading(this.leadKm);
  final double? leadKm;
}

/// Not rank 1, rank known from the top list. The target is the nearest entry
/// above me with a strictly larger total (equal totals share my rank).
class Chase extends NextTarget {
  const Chase(this.gapKm, this.targetRank);
  final double gapKm;
  final int targetRank;
}

/// I am outside the top list: [gapKm] to the last entry in it (>= 0).
class ChaseTopList extends NextTarget {
  const ChaseTopList(this.gapKm, this.limit);
  final double gapKm;
  final int limit;
}

/// No run this week, an empty list, or my rank is unknown (offline).
class NoTarget extends NextTarget {
  const NoTarget();
}

NextTarget nextTargetFor(
  List<RankedEntry> rows,
  OwnStanding? own, {
  int limit = leaderboardLimit,
}) {
  if (own == null || rows.isEmpty || own.rank == null) {
    return const NoTarget();
  }
  final mine = own.entry.totalDistanceKm;
  if (!mine.isFinite || mine <= 0) return const NoTarget();

  if (!own.inTopList) {
    // "Top 50" only makes sense when the list really is full.
    if (rows.length < limit) return const NoTarget();
    final gap = rows.last.totalDistanceKm - mine;
    return ChaseTopList(gap > 0 ? gap : 0, limit);
  }

  final i = rows.indexWhere((r) => r.uid == own.entry.uid);
  if (i < 0) return const NoTarget();
  final me = rows[i];

  if (me.rank == 1) {
    for (var j = i + 1; j < rows.length; j++) {
      if (rows[j].totalDistanceKm < me.totalDistanceKm) {
        return Leading(me.totalDistanceKm - rows[j].totalDistanceKm);
      }
    }
    return const Leading(null);
  }

  for (var j = i - 1; j >= 0; j--) {
    if (rows[j].totalDistanceKm > me.totalDistanceKm) {
      return Chase(rows[j].totalDistanceKm - me.totalDistanceKm, rows[j].rank);
    }
  }
  return const NoTarget(); // unreachable: rank > 1 means someone is ahead
}

// --- Last week -----------------------------------------------------------------

/// "2026-W53" for any moment of the week after it: the id of the ISO week
/// before the one containing [now] (Malaysia time, same as [weekIdFor]).
String previousWeekId(DateTime now) =>
    weekIdFor(now.subtract(const Duration(days: 7)));

/// The signed-in runner's result for a finished week. A runner with no run
/// that week has no result at all (null where this is used).
class LastWeekResult {
  const LastWeekResult({required this.totalKm, required this.rank});

  final double totalKm;

  /// Null when it could not be worked out (the count query needs the network).
  final int? rank;
}
