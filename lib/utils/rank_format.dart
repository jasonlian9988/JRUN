import '../domain/leaderboard_rules.dart';
import 'format.dart';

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

/// Rounds a distance gap UP to 0.1 km, so a runner who is still behind never
/// sees "0.0 km" (0.04 -> 0.1). Tiny float noise (2.3000000000000003) does not
/// push the value to the next tenth.
double roundUpTenth(double km) {
  if (!km.isFinite || km <= 0) return 0;
  final up = (km * 10 - 1e-9).ceilToDouble() / 10;
  return up < 0.1 ? 0.1 : up;
}

String formatGapKm(double km) => roundUpTenth(km).toStringAsFixed(1);

/// The one small line about the next goal, or null when there is nothing to say.
String? nextTargetText(NextTarget target) => switch (target) {
      Chase(:final gapKm, :final targetRank) =>
        '${formatGapKm(gapKm)} km to reach #$targetRank',
      Leading(:final leadKm) => leadKm == null
          ? "You're in the lead"
          : 'You lead by ${formatGapKm(leadKm)} km',
      ChaseTopList(:final gapKm, :final limit) => gapKm <= 0
          ? 'Tied with the top $limit cut-off'
          : '${formatGapKm(gapKm)} km to reach the top $limit',
      NoTarget() => null,
    };

/// "Last week: #3 · 12.40 km", "Last week: 12.40 km" (rank unknown) or
/// "Last week: no runs" (null result).
String lastWeekText(LastWeekResult? result) {
  if (result == null) return 'Last week: no runs';
  final km = '${formatDistanceKm(result.totalKm)} km';
  final rank = result.rank;
  return rank == null ? 'Last week: $km' : 'Last week: #$rank · $km';
}

/// Screen reader label of the rank badge: "Gold medal, rank 1" ... "Rank 5".
String rankBadgeLabel(int rank) => switch (medalForRank(rank)) {
      RankMedal.gold => 'Gold medal, rank $rank',
      RankMedal.silver => 'Silver medal, rank $rank',
      RankMedal.bronze => 'Bronze medal, rank $rank',
      null => 'Rank $rank',
    };
