import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/prediction.dart';

PredictionRun run(double km, int seconds) =>
    PredictionRun(distanceKm: km, durationSeconds: seconds);

/// A run that follows T = 300 * D^exponent exactly (rounded to seconds).
PredictionRun powerRun(double km, double exponent) =>
    run(km, (300 * math.pow(km, exponent)).round());

void main() {
  group('isValidRun', () {
    test('accepts a normal run', () {
      expect(isValidRun(run(5, 1500)), isTrue); // 5:00 per km
    });

    test('rejects runs under 1 km', () {
      expect(isValidRun(run(0.9, 300)), isFalse);
      expect(isValidRun(run(1.0, 300)), isTrue); // boundary is inclusive
    });

    test('rejects impossible paces', () {
      expect(isValidRun(run(5, 600)), isFalse); // 2:00 per km, too fast
      expect(isValidRun(run(5, 4000)), isFalse); // 13:20 per km, too slow
      expect(isValidRun(run(5, 750)), isTrue); // 2:30 per km boundary
      expect(isValidRun(run(5, 3600)), isTrue); // 12:00 per km boundary
    });

    test('rejects zero duration and non-finite distance', () {
      expect(isValidRun(run(5, 0)), isFalse);
      expect(isValidRun(run(double.nan, 1500)), isFalse);
      expect(isValidRun(run(double.infinity, 1500)), isFalse);
    });
  });

  group('riegelSeconds', () {
    test('25:00 for 5 km gives about 52:07 for 10 km', () {
      final t = riegelSeconds(fromSeconds: 1500, fromKm: 5, toKm: 10);
      expect(t, closeTo(3127.4, 0.1));
    });

    test('same distance returns the same time', () {
      expect(riegelSeconds(fromSeconds: 1234, fromKm: 5, toKm: 5),
          closeTo(1234, 1e-9));
    });
  });

  group('predictRaces: not enough data', () {
    test('no runs', () {
      final o = predictRaces(const []);
      expect(o.status, PredictionStatus.notEnoughData);
      expect(o.predictions, isEmpty);
      expect(o.validRunCount, 0);
    });

    test('only short runs (under 2 km) never produce a prediction', () {
      final runs = [for (var i = 0; i < 6; i++) run(1.5, 540 + i * 10)];
      final o = predictRaces(runs);
      expect(o.status, PredictionStatus.notEnoughData);
      expect(o.validRunCount, 6);
    });

    test('invalid runs are ignored', () {
      final o = predictRaces([run(0.5, 200), run(5, 100), run(5, 0)]);
      expect(o.status, PredictionStatus.notEnoughData);
      expect(o.validRunCount, 0);
    });
  });

  group('predictRaces: general estimate (fewer than 5 valid runs)', () {
    test('uses the best-pace run of at least 2 km as anchor', () {
      final o = predictRaces([
        run(3, 900), // 5:00 per km  <- best
        run(5, 1600), // 5:20
        run(2, 700), // 5:50
        run(0.8, 200), // invalid (under 1 km)
      ]);
      expect(o.status, PredictionStatus.general);
      expect(o.validRunCount, 3);
      expect(o.anchor!.distanceKm, 3);
      expect(o.predictions.map((p) => p.distanceKm), [5, 10]);
      expect(o.predictions[0].seconds, 1547); // 900 * (5/3)^1.06
      expect(o.predictions[1].seconds, 3225); // 900 * (10/3)^1.06
    });

    test('a 1 km run is valid but cannot be the anchor', () {
      final o = predictRaces([run(1, 300), run(2.5, 800)]);
      expect(o.status, PredictionStatus.general);
      expect(o.validRunCount, 2);
      expect(o.anchor!.distanceKm, 2.5);
    });

    test('exactly 4 valid runs is still general', () {
      final o = predictRaces([
        run(3, 900), run(4, 1250), run(2, 650), run(5, 1600),
      ]);
      expect(o.status, PredictionStatus.general);
    });

    test('5 km anchor predicts itself for 5 km', () {
      final o = predictRaces([run(5, 1500)]);
      expect(o.predictions[0].seconds, 1500);
      expect(o.predictions[1].seconds, 3127);
    });
  });

  group('predictRaces: personal estimate (5 or more valid runs)', () {
    test('switches to personal at exactly 5 valid runs', () {
      final o = predictRaces([
        run(3, 900), run(4, 1250), run(2, 650), run(5, 1600), run(6, 1950),
      ]);
      expect(o.status, PredictionStatus.personal);
      expect(o.fit!.runCount, 5);
      expect(o.anchor, isNull);
    });

    test('invalid runs do not count toward the 5', () {
      final o = predictRaces([
        run(3, 900), run(4, 1250), run(2, 650), run(5, 1600),
        run(0.5, 200), // invalid
      ]);
      expect(o.status, PredictionStatus.general);
      expect(o.validRunCount, 4);
    });

    test('input order does not matter', () {
      final runs = [
        run(3, 900), run(4, 1250), run(2, 650), run(5, 1600), run(6, 1950),
      ];
      final a = predictRaces(runs);
      final b = predictRaces(runs.reversed);
      expect(a.predictions[0].seconds, b.predictions[0].seconds);
      expect(a.predictions[1].seconds, b.predictions[1].seconds);
    });

    test('10 km takes longer than 5 km', () {
      final o = predictRaces([
        run(3, 900), run(4, 1250), run(2, 650), run(5, 1600), run(6, 1950),
      ]);
      expect(o.predictions[1].seconds, greaterThan(o.predictions[0].seconds));
    });

    test('five runs, none of them 2 km or longer: no prediction', () {
      final runs = [for (var i = 0; i < 5; i++) run(1.2 + i * 0.15, 400 + i * 60)];
      expect(predictRaces(runs).status, PredictionStatus.notEnoughData);
    });
  });

  group('fitPersonal', () {
    test('no spread in distance: exponent is exactly Riegel, time is the '
        'geometric mean', () {
      final runs = [
        run(5, 1500), run(5, 1560), run(5, 1440), run(5, 1620), run(5, 1500),
      ];
      final fit = fitPersonal(runs);
      expect(fit.b, closeTo(1.06, 1e-9));
      expect(fit.predictSeconds(5), closeTo(1522.78, 0.01));
      expect(fit.predictSeconds(10), closeTo(3174.89, 0.05));
    });

    test('large spread: exponent is close to the true one', () {
      final runs = [for (final d in [1.0, 2.0, 3.0, 5.0, 8.0]) powerRun(d, 1.10)];
      final fit = fitPersonal(runs);
      expect(fit.b, closeTo(1.10, 0.02));
      // ... and without shrinkage it is the plain least-squares slope.
      expect(fitPersonal(runs, lambda: 0).b, closeTo(1.10, 0.01));
    });

    test('shrinkage pulls the slope toward 1.06', () {
      final runs = [for (final d in [1.0, 2.0, 3.0, 5.0, 8.0]) powerRun(d, 1.10)];
      final plain = fitPersonal(runs, lambda: 0).b;
      final shrunk = fitPersonal(runs).b;
      final strong = fitPersonal(runs, lambda: 100).b;
      expect((shrunk - 1.06).abs(), lessThan((plain - 1.06).abs()));
      expect((strong - 1.06).abs(), lessThan((shrunk - 1.06).abs()));
    });

    test('data that follows Riegel exactly reproduces Riegel', () {
      final runs = [
        for (final d in [1.5, 2.0, 3.0, 5.0, 8.0]) powerRun(d, 1.06),
      ];
      final fit = fitPersonal(runs);
      expect(fit.b, closeTo(1.06, 0.01));
      expect(fit.predictSeconds(5), closeTo(300 * math.pow(5, 1.06), 3));
      expect(fit.predictSeconds(10), closeTo(300 * math.pow(10, 1.06), 6));
    });

    test('exponent is clamped, and the line still passes through the '
        'centroid', () {
      final ds = [1.0, 2.0, 3.0, 5.0, 8.0];
      final runs = [for (final d in ds) powerRun(d, 1.5)];
      final fit = fitPersonal(runs, lambda: 0);
      expect(fit.rawB, greaterThan(1.15));
      expect(fit.b, 1.15);

      final meanX = ds.map(math.log).reduce((p, c) => p + c) / ds.length;
      final meanY = runs
              .map((r) => math.log(r.durationSeconds.toDouble()))
              .reduce((p, c) => p + c) /
          runs.length;
      expect(fit.predictSeconds(math.exp(meanX)), closeTo(math.exp(meanY), 1e-6));
    });

    test('lower clamp at 1.00', () {
      final runs = [for (final d in [1.0, 2.0, 3.0, 5.0, 8.0]) powerRun(d, 0.8)];
      final fit = fitPersonal(runs, lambda: 0);
      expect(fit.b, 1.0);
    });

    test('no spread and no shrinkage falls back to the Riegel exponent', () {
      final fit = fitPersonal([run(5, 1500), run(5, 1500)], lambda: 0);
      expect(fit.b, 1.06);
      expect(fit.predictSeconds(5).isFinite, isTrue);
    });
  });
}
