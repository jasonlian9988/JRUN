/// Pace per kilometre of a saved run (pure Dart, no Flutter imports). Shared
/// by the Splits table and the pace trend chart on the activity detail
/// screen, so both read from the same rows.
library;

/// One row: a full kilometre, or the partial distance left over at the end.
class KmSplit {
  const KmSplit({
    required this.index,
    required this.km,
    required this.paceSecPerKm,
    required this.partial,
  });

  /// 1-based kilometre number (the partial row continues this count).
  final int index;

  /// Distance this row covers (1.0 for a full kilometre).
  final double km;

  final double paceSecPerKm;
  final bool partial;
}

/// One row per completed kilometre (from `splitSeconds`, moving time only)
/// plus, when at least 100 m are left over, one partial row for the
/// remainder. Mirrors how `RunSession` records `splitSeconds`.
List<KmSplit> kmSplits({
  required List<int> splitSeconds,
  required double distanceKm,
  required int durationSeconds,
}) {
  final rows = <KmSplit>[];
  for (var i = 0; i < splitSeconds.length; i++) {
    if (splitSeconds[i] > 0) {
      rows.add(KmSplit(
        index: i + 1,
        km: 1,
        paceSecPerKm: splitSeconds[i].toDouble(),
        partial: false,
      ));
    }
  }
  final partialKm = distanceKm - splitSeconds.length;
  final usedSec = splitSeconds.fold<int>(0, (sum, e) => sum + e);
  final restSec = durationSeconds - usedSec;
  if (partialKm >= 0.10 && restSec > 0) {
    rows.add(KmSplit(
      index: splitSeconds.length + 1,
      km: partialKm,
      paceSecPerKm: restSec / partialKm,
      partial: true,
    ));
  }
  return rows;
}
