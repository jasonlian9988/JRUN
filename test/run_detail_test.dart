import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/run_detail.dart';

void main() {
  group('kmSplits', () {
    test('one row per full kilometre, no partial', () {
      final rows = kmSplits(
        splitSeconds: [300, 310, 295],
        distanceKm: 3.0,
        durationSeconds: 905,
      );
      expect(rows.length, 3);
      expect(rows.map((r) => r.index), [1, 2, 3]);
      expect(rows.every((r) => r.km == 1 && !r.partial), isTrue);
      expect(rows[1].paceSecPerKm, 310);
    });

    test('a partial row is added when >= 100 m are left over', () {
      final rows = kmSplits(
        splitSeconds: [300, 310],
        distanceKm: 2.3,
        durationSeconds: 300 + 310 + 69,
      );
      expect(rows.length, 3);
      final last = rows.last;
      expect(last.partial, isTrue);
      expect(last.index, 3);
      expect(last.km, closeTo(0.3, 1e-9));
      expect(last.paceSecPerKm, closeTo(69 / 0.3, 1e-9));
    });

    test('less than 100 m left over: no partial row', () {
      final rows = kmSplits(
        splitSeconds: [300],
        distanceKm: 1.05,
        durationSeconds: 315,
      );
      expect(rows.length, 1);
      expect(rows.single.partial, isFalse);
    });

    test('zero-second splits (not yet recorded) are skipped', () {
      final rows = kmSplits(
        splitSeconds: [300, 0, 290],
        distanceKm: 3.0,
        durationSeconds: 590,
      );
      expect(rows.map((r) => r.index), [1, 3]);
    });

    test('no splits and no distance gives an empty list', () {
      expect(
        kmSplits(splitSeconds: const [], distanceKm: 0, durationSeconds: 0),
        isEmpty,
      );
    });

    test('a very short run under 100 m with no splits gives no rows', () {
      final rows = kmSplits(
        splitSeconds: const [],
        distanceKm: 0.08,
        durationSeconds: 40,
      );
      expect(rows, isEmpty);
    });
  });
}
