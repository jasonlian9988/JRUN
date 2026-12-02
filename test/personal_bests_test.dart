import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/personal_bests.dart';

final _t0 = DateTime.utc(2026, 11, 1, 0);

/// A valid run: 6:00 per km unless [seconds] says otherwise.
RecordRun run(
  String id,
  double km, {
  int? seconds,
  List<int> splits = const [],
  int gap = 0,
  int day = 0,
}) =>
    RecordRun(
      id: id,
      startedAt: _t0.add(Duration(days: day)),
      distanceKm: km,
      durationSeconds: seconds ?? (km * 360).round(),
      splitSeconds: splits,
      maxGapSeconds: gap,
    );

void main() {
  group('which runs count', () {
    test('zero runs: no records', () {
      final b = personalBestsFor(const []);
      for (final kind in PersonalBestKind.values) {
        expect(b[kind], isNull, reason: '$kind');
      }
    });

    test('an invalid pace is ignored (walk and GPS jump)', () {
      final b = personalBestsFor([
        run('walk', 8, seconds: 8 * 800), // 13:20 per km
        run('jump', 20, seconds: 20 * 100), // 1:40 per km
        run('ok', 3),
      ]);
      expect(b[PersonalBestKind.longestDistance]!.activityId, 'ok');
      expect(b[PersonalBestKind.longestTime]!.activityId, 'ok');
    });

    test('runs under 1 km never count', () {
      expect(personalBestsFor([run('short', 0.99)])[PersonalBestKind.longestDistance],
          isNull);
      expect(personalBestsFor([run('one', 1.0)])[PersonalBestKind.longestDistance]!
          .value, 1.0);
    });

    test('a GPS gap of more than 60 s is ignored, 60 s itself counts', () {
      final b = personalBestsFor([
        run('gap61', 9, gap: 61),
        run('gap60', 4, gap: 60),
      ]);
      expect(maxRecordGapSeconds, 60);
      expect(b[PersonalBestKind.longestDistance]!.activityId, 'gap60');
      expect(countsForRecords(run('x', 5, gap: 61)), isFalse);
      expect(countsForRecords(run('x', 5, gap: 60)), isTrue);
    });
  });

  group('the four records', () {
    test('longest distance and longest time can come from different runs', () {
      final b = personalBestsFor([
        run('far', 10.2, seconds: 3300), // 5:24 per km
        run('long', 9.0, seconds: 4200), // 7:47 per km
      ]);
      expect(b[PersonalBestKind.longestDistance]!.value, 10.2);
      expect(b[PersonalBestKind.longestDistance]!.activityId, 'far');
      expect(b[PersonalBestKind.longestTime]!.value, 4200);
      expect(b[PersonalBestKind.longestTime]!.activityId, 'long');
    });

    test('fastest 1 km is the smallest split', () {
      final b = personalBestsFor([
        run('a', 3, splits: [360, 340, 355]),
        run('b', 2, splits: [350, 345]),
      ]);
      expect(b[PersonalBestKind.fastest1k]!.value, 340);
      expect(b[PersonalBestKind.fastest1k]!.activityId, 'a');
    });

    test('a split outside the valid pace window is not a record', () {
      final b = personalBestsFor([
        run('jump', 3, splits: [100, 360, 0, 380]), // 1:40 is a GPS jump
      ]);
      expect(b[PersonalBestKind.fastest1k]!.value, 360);
    });

    test('fastest 5 km needs 5 full-km splits: 4 are not enough', () {
      final b = personalBestsFor([run('four', 4.6, splits: [300, 300, 300, 300])]);
      expect(b[PersonalBestKind.fastest5k], isNull);
      expect(b[PersonalBestKind.fastest1k]!.value, 300);
    });

    test('fastest 5 km: exactly 5 splits give their sum', () {
      final b = personalBestsFor([
        run('five', 5.1, splits: [360, 350, 340, 330, 320]),
      ]);
      expect(b[PersonalBestKind.fastest5k]!.value, 1700);
    });

    test('fastest 5 km is the best 5 consecutive splits', () {
      final b = personalBestsFor([
        //            a    b    c    d    e    f    g
        run('seven', 7.2,
            splits: [400, 360, 300, 300, 300, 300, 300]),
      ]);
      // Windows: 1660, 1560, 1500 -> the last five.
      expect(b[PersonalBestKind.fastest5k]!.value, 1500);
    });

    test('a 5 km window with an impossible split is skipped', () {
      final b = personalBestsFor([
        run('jump', 6.1, splits: [300, 300, 100, 300, 300, 330]),
      ]);
      expect(b[PersonalBestKind.fastest5k], isNull);
    });

    test('on equal values the earlier run keeps the record', () {
      final b = personalBestsFor([
        run('later', 5, day: 3),
        run('earlier', 5, day: 1),
      ]);
      expect(b[PersonalBestKind.longestDistance]!.activityId, 'earlier');
    });
  });

  group('brokenRecords', () {
    test('the first run only sets a baseline: nothing is broken', () {
      final after = personalBestsFor([
        run('first', 5.2, splits: [350, 350, 350, 350, 350]),
      ]);
      expect(after[PersonalBestKind.longestDistance], isNotNull);
      expect(brokenRecords(PersonalBests.empty, after), isEmpty);
    });

    test('an equal value is not broken', () {
      final before = personalBestsFor([run('a', 5, splits: [350])]);
      final after = personalBestsFor([
        run('a', 5, splits: [350]),
        run('b', 5, splits: [350], day: 1),
      ]);
      expect(brokenRecords(before, after), isEmpty);
    });

    test('a worse run breaks nothing', () {
      final before = personalBestsFor([run('a', 8, splits: [330])]);
      final after = personalBestsFor([
        run('a', 8, splits: [330]),
        run('b', 3, splits: [360], day: 1),
      ]);
      expect(brokenRecords(before, after), isEmpty);
    });

    test('one run can break several records at once', () {
      final old = run('old', 5.1,
          seconds: 1900, splits: [370, 370, 370, 370, 370]);
      final now = run('new', 6.2,
          seconds: 2100, splits: [340, 330, 335, 340, 345, 350], day: 1);
      final broken = brokenRecords(
        personalBestsFor([old]),
        personalBestsFor([old, now]),
      );
      expect(broken.map((b) => b.kind), PersonalBestKind.values);
      final distance = broken.first;
      expect(distance.oldValue, 5.1);
      expect(distance.newValue, 6.2);
      expect(distance.activityId, 'new');
      final five = broken.last;
      expect(five.oldValue, 1850);
      expect(five.newValue, 1690);
    });

    test('a record set for the first time next to a broken one is not listed',
        () {
      final old = run('old', 4.2, splits: [360, 360, 360, 360]);
      final now = run('new', 5.3, splits: [350, 350, 350, 350, 350], day: 1);
      final broken = brokenRecords(
        personalBestsFor([old]),
        personalBestsFor([old, now]),
      );
      // Fastest 5 km did not exist before: a baseline, not broken.
      expect(broken.map((b) => b.kind), [
        PersonalBestKind.longestDistance,
        PersonalBestKind.longestTime,
        PersonalBestKind.fastest1k,
      ]);
    });

    test('isBetter: longer wins for distance and time, shorter for speed', () {
      expect(PersonalBestKind.longestDistance.isBetter(5.1, 5.0), isTrue);
      expect(PersonalBestKind.longestTime.isBetter(100, 100), isFalse);
      expect(PersonalBestKind.fastest1k.isBetter(299, 300), isTrue);
      expect(PersonalBestKind.fastest5k.isBetter(1501, 1500), isFalse);
    });
  });
}
