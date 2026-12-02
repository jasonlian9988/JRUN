/// Personal bests, derived in memory from the runner's saved runs (pure Dart).
///
/// Nothing is stored: the records are computed again from the runs whenever
/// they are needed. Only runs that pass the prediction's valid-run rule
/// (`isValidRun`: >= 1 km, duration > 0, pace 2:30 - 12:00 per km) and whose
/// longest GPS gap is at most [maxRecordGapSeconds] can set a record.
library;

import 'prediction.dart'
    show
        PredictionRun,
        isValidRun,
        maxValidPaceSecPerKm,
        minValidPaceSecPerKm;

/// A run whose longest GPS gap is MORE than this many seconds cannot set a
/// record: its distance or splits may be wrong (decided with the student,
/// 23 Nov). The detail screen warns about gaps from 30 s.
const int maxRecordGapSeconds = 60;

/// Full-km splits needed for a 5 km record.
const int fiveKmSplits = 5;

/// What the records need from a saved run.
class RecordRun {
  const RecordRun({
    required this.id,
    required this.startedAt,
    required this.distanceKm,
    required this.durationSeconds,
    this.splitSeconds = const [],
    this.maxGapSeconds = 0,
  });

  final String id;
  final DateTime startedAt;
  final double distanceKm;

  /// Moving time in seconds.
  final int durationSeconds;

  /// Seconds of each full km, in order.
  final List<int> splitSeconds;
  final int maxGapSeconds;
}

/// The run may set a record: a valid run without a long GPS gap.
bool countsForRecords(RecordRun r) =>
    isValidRun(
        PredictionRun(distanceKm: r.distanceKm, durationSeconds: r.durationSeconds)) &&
    r.maxGapSeconds <= maxRecordGapSeconds;

/// A single km split that can be a record: inside the valid pace window.
/// A GPS jump inside an otherwise valid run would otherwise give an
/// impossible fastest km that could never be beaten.
bool _usableSplit(int seconds) =>
    seconds >= minValidPaceSecPerKm && seconds <= maxValidPaceSecPerKm;

enum PersonalBestKind {
  /// Longest single run, km.
  longestDistance,

  /// Longest single run by moving time, seconds.
  longestTime,

  /// Fastest full km split, seconds.
  fastest1k,

  /// Fastest 5 consecutive full-km splits, seconds.
  fastest5k;

  /// Longer is better for distance and time, shorter for the fastest ones.
  bool get higherIsBetter =>
      this == PersonalBestKind.longestDistance ||
      this == PersonalBestKind.longestTime;

  /// [a] is a better value than [b] (equal is not better).
  bool isBetter(double a, double b) => higherIsBetter ? a > b : a < b;
}

/// One record and the run that set it.
class PersonalBest {
  const PersonalBest({
    required this.kind,
    required this.value,
    required this.activityId,
  });

  final PersonalBestKind kind;

  /// km for [PersonalBestKind.longestDistance], seconds for the others.
  final double value;
  final String activityId;
}

/// The four records; a missing one has not been set yet.
class PersonalBests {
  const PersonalBests(this.records);

  static const empty = PersonalBests({});

  final Map<PersonalBestKind, PersonalBest> records;

  PersonalBest? operator [](PersonalBestKind kind) => records[kind];
}

/// The records of [runs] (any order). On equal values the earlier run keeps
/// the record: it got there first.
PersonalBests personalBestsFor(Iterable<RecordRun> runs) {
  final eligible = runs.where(countsForRecords).toList()
    ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final best = <PersonalBestKind, PersonalBest>{};

  void offer(PersonalBestKind kind, double? value, String id) {
    if (value == null || !value.isFinite) return;
    final current = best[kind];
    if (current == null || kind.isBetter(value, current.value)) {
      best[kind] =
          PersonalBest(kind: kind, value: value, activityId: id);
    }
  }

  for (final r in eligible) {
    offer(PersonalBestKind.longestDistance, r.distanceKm, r.id);
    offer(PersonalBestKind.longestTime, r.durationSeconds.toDouble(), r.id);
    offer(PersonalBestKind.fastest1k, _fastestSplit(r.splitSeconds), r.id);
    offer(PersonalBestKind.fastest5k, _fastestFive(r.splitSeconds), r.id);
  }
  return PersonalBests(best);
}

double? _fastestSplit(List<int> splits) {
  int? min;
  for (final s in splits) {
    if (!_usableSplit(s)) continue;
    if (min == null || s < min) min = s;
  }
  return min?.toDouble();
}

/// The smallest sum of [fiveKmSplits] consecutive splits. A window that
/// contains an unusable split is skipped.
double? _fastestFive(List<int> splits) {
  int? min;
  for (var i = 0; i + fiveKmSplits <= splits.length; i++) {
    final window = splits.sublist(i, i + fiveKmSplits);
    if (!window.every(_usableSplit)) continue;
    final sum = window.fold(0, (a, b) => a + b);
    if (min == null || sum < min) min = sum;
  }
  return min?.toDouble();
}

/// A record beaten by a new run.
class BrokenRecord {
  const BrokenRecord({
    required this.kind,
    required this.oldValue,
    required this.newValue,
    required this.activityId,
  });

  final PersonalBestKind kind;

  /// The value before. Nullable in the type, but always set today: a record
  /// without a previous value is a first baseline, not a broken record.
  final double? oldValue;
  final double newValue;

  /// The run that set the new record.
  final String activityId;
}

/// The records that [after] beats compared with [before], in the order of
/// [PersonalBestKind]. A record that did not exist before is NOT broken (the
/// first run only sets a baseline), and an equal value is not broken.
List<BrokenRecord> brokenRecords(PersonalBests before, PersonalBests after) {
  final broken = <BrokenRecord>[];
  for (final kind in PersonalBestKind.values) {
    final old = before[kind];
    final now = after[kind];
    if (old == null || now == null) continue;
    if (kind.isBetter(now.value, old.value)) {
      broken.add(BrokenRecord(
        kind: kind,
        oldValue: old.value,
        newValue: now.value,
        activityId: now.activityId,
      ));
    }
  }
  return broken;
}
