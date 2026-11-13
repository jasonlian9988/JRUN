import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/prediction.dart';
import 'package:JRun/domain/run_review.dart';
import 'package:JRun/utils/run_review_text.dart';

/// Hints for a run of [km] at an average pace of [paceSec] seconds per km.
List<ReviewHint> _at(double km, double paceSec) =>
    reviewHints(distanceKm: km, durationSeconds: (km * paceSec).round());

void main() {
  group('pace hints', () {
    test('a normal pace gives no hint', () {
      expect(_at(5, 330), isEmpty); // 5:30 per km
    });

    test('2:20 per km is unusually fast', () {
      expect(_at(5, 140), [ReviewHint.unusuallyFast]);
    });

    test('12:30 per km is very slow for running', () {
      expect(_at(5, 750), [ReviewHint.slowForRunning]);
    });

    test('exactly 150 and 720 s/km are still fine (the prediction accepts them)',
        () {
      expect(reviewHints(distanceKm: 2, durationSeconds: 300), isEmpty);
      expect(reviewHints(distanceKm: 2, durationSeconds: 1440), isEmpty);
    });

    test('one second per km beyond a limit gives the hint', () {
      expect(reviewHints(distanceKm: 2, durationSeconds: 298),
          [ReviewHint.unusuallyFast]); // 149 s/km
      expect(reviewHints(distanceKm: 2, durationSeconds: 1442),
          [ReviewHint.slowForRunning]); // 721 s/km
    });

    test('the limits are the ones the prediction uses', () {
      // 5 km at the limit pace: valid for the prediction and no hint.
      for (final pace in [minValidPaceSecPerKm, maxValidPaceSecPerKm]) {
        final run = PredictionRun(
            distanceKm: 5, durationSeconds: (5 * pace).round());
        expect(isValidRun(run), isTrue);
        expect(
          reviewHints(
              distanceKm: run.distanceKm, durationSeconds: run.durationSeconds),
          isEmpty,
        );
      }
    });
  });

  group('distance hint', () {
    test('0.8 km at a normal pace is short for prediction', () {
      expect(_at(0.8, 330), [ReviewHint.shortForPrediction]);
    });

    test('exactly 1.0 km is long enough, just under is not', () {
      expect(_at(1.0, 330), isEmpty);
      expect(_at(0.99, 330), [ReviewHint.shortForPrediction]);
    });
  });

  group('two hints', () {
    test('fast and short: two hints, the pace hint first', () {
      expect(_at(0.6, 120), [
        ReviewHint.unusuallyFast,
        ReviewHint.shortForPrediction,
      ]);
    });

    test('slow and short: two hints, the pace hint first', () {
      expect(_at(0.5, 800), [
        ReviewHint.slowForRunning,
        ReviewHint.shortForPrediction,
      ]);
    });

    test('never more than two', () {
      const kms = <double>[0.1, 0.5, 0.99, 1, 3, 42];
      const paces = <double>[30, 149, 150, 400, 720, 721, 2000];
      for (final km in kms) {
        for (final pace in paces) {
          expect(_at(km, pace).length, lessThanOrEqualTo(2));
        }
      }
    });
  });

  group('bad input never throws', () {
    test('zero, negative, NaN and infinite distance: no hints', () {
      for (final km in [0.0, -1.0, double.nan, double.infinity,
          double.negativeInfinity]) {
        expect(reviewHints(distanceKm: km, durationSeconds: 600), isEmpty,
            reason: 'distance $km');
      }
    });

    test('zero or negative duration: no pace hint', () {
      expect(reviewHints(distanceKm: 5, durationSeconds: 0), isEmpty);
      expect(reviewHints(distanceKm: 5, durationSeconds: -10), isEmpty);
      // The distance hint does not depend on the duration.
      expect(reviewHints(distanceKm: 0.5, durationSeconds: 0),
          [ReviewHint.shortForPrediction]);
    });

    test('a tiny distance that overflows the pace gives no pace hint', () {
      expect(
        reviewHints(distanceKm: 1e-320, durationSeconds: 600),
        [ReviewHint.shortForPrediction],
      );
    });
  });

  group('reviewHintText', () {
    test('has the agreed wording', () {
      expect(reviewHintText(ReviewHint.unusuallyFast),
          'This pace looks unusually fast. GPS may have been inaccurate.');
      expect(
          reviewHintText(ReviewHint.slowForRunning),
          "This pace is very slow for running. It won't count towards race "
          'predictions.');
      expect(reviewHintText(ReviewHint.shortForPrediction),
          "Runs under 1 km aren't used for race predictions.");
    });

    test('every hint has its own non-empty text', () {
      final texts = ReviewHint.values.map(reviewHintText).toSet();
      expect(texts.length, ReviewHint.values.length);
      expect(texts.every((t) => t.isNotEmpty), isTrue);
    });
  });
}
