/// Hints for the run review page (pure Dart, no Flutter).
///
/// A hint only informs the runner: nothing here ever blocks saving. The limits
/// are the ones the race prediction uses, so the two cannot drift apart.
library;

import 'prediction.dart';

enum ReviewHint {
  /// Average pace faster than [minValidPaceSecPerKm]: the GPS was probably off.
  unusuallyFast,

  /// Average pace slower than [maxValidPaceSecPerKm]: not used for predictions.
  slowForRunning,

  /// Shorter than [minValidRunKm]: not used for predictions.
  shortForPrediction,
}

/// At most two hints: the pace hint first (a run has only one), then the
/// distance hint. Invalid input (not finite, zero or negative distance) gives
/// no hints and never throws; a duration of zero or less only removes the pace
/// hint.
List<ReviewHint> reviewHints({
  required double distanceKm,
  required int durationSeconds,
}) {
  if (!distanceKm.isFinite || distanceKm <= 0) return const [];

  final hints = <ReviewHint>[];
  if (durationSeconds > 0) {
    final pace = durationSeconds / distanceKm;
    if (pace.isFinite) {
      if (pace < minValidPaceSecPerKm) {
        hints.add(ReviewHint.unusuallyFast);
      } else if (pace > maxValidPaceSecPerKm) {
        hints.add(ReviewHint.slowForRunning);
      }
    }
  }
  if (distanceKm < minValidRunKm) hints.add(ReviewHint.shortForPrediction);
  return hints;
}
