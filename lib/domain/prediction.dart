/// 5 km / 10 km finishing-time prediction (pure Dart, no Flutter).
///
/// Rules: see "Prediction spec" in docs/STATUS.md. Everything is computed on
/// the device from the runner's own runs and is never stored.
library;

import 'dart:math' as math;

// --- Constants (named so the report and the tests can refer to them) ------

/// A run counts only if it is at least this long ...
const double minValidRunKm = 1.0;

/// ... and its pace is inside this window (sec per km: 2:30 - 12:00).
const double minValidPaceSecPerKm = 150;
const double maxValidPaceSecPerKm = 720;

/// At least one valid run this long is needed before any prediction.
const double minAnchorRunKm = 2.0;

/// Valid runs needed for the personal (regression) estimate.
const int minRunsForPersonal = 5;

/// Riegel's fatigue exponent: T2 = T1 * (D2 / D1) ^ 1.06.
const double riegelExponent = 1.06;

/// Ridge strength: how hard the fitted slope is pulled toward [riegelExponent].
/// Starting value; tune with leave-one-out on real runs.
const double shrinkageLambda = 0.5;

/// The fitted exponent is kept inside this range.
const double minFittedExponent = 1.00;
const double maxFittedExponent = 1.15;

/// Distances that are predicted.
const List<double> predictionDistancesKm = [5, 10];

// --- Input ------------------------------------------------------------------

/// One finished run, as the predictor sees it.
class PredictionRun {
  const PredictionRun({required this.distanceKm, required this.durationSeconds});

  final double distanceKm;

  /// Moving time in seconds.
  final int durationSeconds;

  double get paceSecPerKm => durationSeconds / distanceKm;
}

bool isValidRun(PredictionRun r) {
  final d = r.distanceKm;
  if (!d.isFinite || d < minValidRunKm || r.durationSeconds <= 0) return false;
  final pace = r.paceSecPerKm;
  return pace >= minValidPaceSecPerKm && pace <= maxValidPaceSecPerKm;
}

// --- Riegel -----------------------------------------------------------------

/// Time over [toKm] from one run of [fromKm] in [fromSeconds].
double riegelSeconds({
  required double fromSeconds,
  required double fromKm,
  required double toKm,
  double exponent = riegelExponent,
}) =>
    fromSeconds * math.pow(toKm / fromKm, exponent).toDouble();

// --- Personal fit -----------------------------------------------------------

/// ln(T) = a + b * ln(D).
class PersonalFit {
  const PersonalFit({
    required this.a,
    required this.b,
    required this.rawB,
    required this.runCount,
  });

  final double a;

  /// Exponent actually used (shrunk, then clamped).
  final double b;

  /// Exponent after shrinkage but before clamping (for the explanation panel).
  final double rawB;

  final int runCount;

  double predictSeconds(double distanceKm) =>
      math.exp(a + b * math.log(distanceKm));
}

/// Ridge least squares with the slope shrunk toward [riegelExponent]:
///   b = (Sxy + lambda * 1.06) / (Sxx + lambda),   a = mean(y) - b * mean(x)
/// where x = ln(distance), y = ln(time), Sxx / Sxy use values centred on
/// their means. [runs] must already be valid and non-empty.
PersonalFit fitPersonal(
  List<PredictionRun> runs, {
  double lambda = shrinkageLambda,
}) {
  final n = runs.length;
  final xs = [for (final r in runs) math.log(r.distanceKm)];
  final ys = [for (final r in runs) math.log(r.durationSeconds.toDouble())];
  final meanX = xs.reduce((p, c) => p + c) / n;
  final meanY = ys.reduce((p, c) => p + c) / n;

  var sxx = 0.0;
  var sxy = 0.0;
  for (var i = 0; i < n; i++) {
    final dx = xs[i] - meanX;
    sxx += dx * dx;
    sxy += dx * (ys[i] - meanY);
  }

  final denominator = sxx + lambda;
  final rawB = denominator <= 0
      ? riegelExponent // no spread and no shrinkage: nothing to fit
      : (sxy + lambda * riegelExponent) / denominator;
  final b = rawB.clamp(minFittedExponent, maxFittedExponent).toDouble();
  // The line always passes through the centroid, also after clamping.
  final a = meanY - b * meanX;
  return PersonalFit(a: a, b: b, rawB: rawB, runCount: n);
}

// --- Result -----------------------------------------------------------------

enum PredictionStatus {
  /// No valid run of at least [minAnchorRunKm].
  notEnoughData,

  /// Riegel from the best recent run ("General estimate").
  general,

  /// Regression on the runner's own runs ("Personal estimate").
  personal,
}

class RacePrediction {
  const RacePrediction({required this.distanceKm, required this.seconds});

  final double distanceKm;
  final int seconds;
}

class PredictionOutcome {
  const PredictionOutcome({
    required this.status,
    required this.validRunCount,
    this.predictions = const [],
    this.fit,
    this.anchor,
  });

  final PredictionStatus status;

  /// Valid runs found among the input (also shown when data is not enough).
  final int validRunCount;

  /// 5 km and 10 km, empty when [status] is notEnoughData.
  final List<RacePrediction> predictions;

  /// Set for a personal estimate.
  final PersonalFit? fit;

  /// The run the general estimate is based on.
  final PredictionRun? anchor;
}

/// Works out the 5 km / 10 km prediction for [runs] (any mix of valid and
/// invalid runs, any order).
PredictionOutcome predictRaces(
  Iterable<PredictionRun> runs, {
  List<double> distancesKm = predictionDistancesKm,
  double lambda = shrinkageLambda,
}) {
  final valid = runs.where(isValidRun).toList();
  final longRuns = valid.where((r) => r.distanceKm >= minAnchorRunKm).toList();

  if (longRuns.isEmpty) {
    return PredictionOutcome(
      status: PredictionStatus.notEnoughData,
      validRunCount: valid.length,
    );
  }

  if (valid.length >= minRunsForPersonal) {
    final fit = fitPersonal(valid, lambda: lambda);
    return PredictionOutcome(
      status: PredictionStatus.personal,
      validRunCount: valid.length,
      fit: fit,
      predictions: [
        for (final d in distancesKm)
          RacePrediction(distanceKm: d, seconds: fit.predictSeconds(d).round()),
      ],
    );
  }

  // General estimate: the run with the best pace among the long ones.
  final anchor = longRuns.reduce(
      (best, r) => r.paceSecPerKm < best.paceSecPerKm ? r : best);
  return PredictionOutcome(
    status: PredictionStatus.general,
    validRunCount: valid.length,
    anchor: anchor,
    predictions: [
      for (final d in distancesKm)
        RacePrediction(
          distanceKm: d,
          seconds: riegelSeconds(
            fromSeconds: anchor.durationSeconds.toDouble(),
            fromKm: anchor.distanceKm,
            toKm: d,
          ).round(),
        ),
    ],
  );
}
