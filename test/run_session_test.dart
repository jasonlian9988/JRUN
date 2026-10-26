import 'dart:math' as math;

import 'package:JRun/domain/run_session.dart';
import 'package:flutter_test/flutter_test.dart';

const _lat0 = 3.1436;
const _lng0 = 101.6882;

/// A fix [east] metres east and [north] metres north of the origin.
FixPoint fixAt(double east, {double north = 0, double accuracy = 5}) {
  return FixPoint(
    lat: _lat0 + north / 111320.0,
    lng: _lng0 + east / (111320.0 * math.cos(_lat0 * math.pi / 180)),
    accuracy: accuracy,
  );
}

class _Clock {
  DateTime now = DateTime.utc(2026, 10, 21, 8);
  void advance(int seconds) => now = now.add(Duration(seconds: seconds));
}

void main() {
  late _Clock clock;
  late RunSession session;

  setUp(() {
    clock = _Clock();
    session = RunSession(now: () => clock.now);
  });

  /// 60 fixes, one every 2 s, 5.6 m apart (2.8 m/s) = 336 m of path.
  void runStraight({int fixes = 60, int? spikeAt}) {
    for (var i = 1; i <= fixes; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i, north: i == spikeAt ? 80 : 0));
    }
  }

  test('fixes before start are ignored', () {
    session.addFix(fixAt(10));
    expect(session.distanceMeters, 0);
    expect(session.route, isEmpty);
  });

  test('straight run: distance close to the path, time is moving time', () {
    session.start();
    runStraight();
    // Before finishing, the median smoothing lags behind the last fixes.
    expect(session.distanceMeters, closeTo(318.8, 3));
    session.finish();
    // Finishing counts the tail: 59 steps of 5.6 m = 330.4 m between the
    // first and the last fix.
    expect(session.distanceMeters, closeTo(330.0, 3));
    expect(session.elapsedSeconds, 120);
    expect(session.avgPaceSecPerKm, closeTo(363.6, 5));
    expect(session.isTooShort, isFalse);
  });

  test('finishing adds the last fixes that smoothing held back', () {
    session.start();
    runStraight();
    final before = session.distanceMeters;
    session.finish();
    expect(session.distanceMeters - before, closeTo(11.2, 1));
  });

  test('a single bad fix 80 m off the path does not change the distance', () {
    session.start();
    runStraight(spikeAt: 30);
    session.finish();
    expect(session.distanceMeters, closeTo(330.0, 3));
  });

  test('a bad fix as the very last fix is not added at finish', () {
    session.start();
    for (var i = 1; i <= 29; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i));
    }
    clock.advance(2);
    session.addFix(fixAt(5.6 * 30, north: 80));
    session.finish();
    // The 80 m jump is far beyond the 40 m tail limit and must not count.
    expect(session.distanceMeters, closeTo(151.0, 4));
  });

  test('paused time and movement while paused are not counted', () {
    session.start();
    for (var i = 1; i <= 30; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i));
    }
    session.pause();
    for (var i = 31; i <= 60; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i)); // ignored while paused
    }
    session.resume();
    for (var i = 61; i <= 90; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i));
    }
    session.finish();
    expect(session.elapsedSeconds, 120); // 60 s + 60 s, the 60 s pause is excluded
    expect(session.distanceMeters, closeTo(324.4, 6));
  });

  test('pause and resume in the wrong state do nothing', () {
    session.resume(); // idle
    session.pause(); // idle
    expect(session.state, SessionState.idle);
    session.start();
    session.resume(); // already running
    expect(session.state, SessionState.running);
  });

  test('standing still with small jitter adds no distance', () {
    session.start();
    for (var i = 0; i < 60; i++) {
      clock.advance(2);
      session.addFix(fixAt(i.isEven ? 1.5 : -1.5));
    }
    session.finish();
    expect(session.distanceMeters, lessThan(1));
    expect(session.route.length, 1);
  });

  test('fixes with poor accuracy are ignored', () {
    session.start();
    for (var i = 1; i <= 60; i++) {
      clock.advance(2);
      session.addFix(fixAt(5.6 * i, accuracy: 50));
    }
    expect(session.distanceMeters, 0);
    expect(session.route, isEmpty);
  });

  test('a very short walk is too short to save', () {
    session.start();
    for (var i = 1; i <= 5; i++) {
      clock.advance(2);
      session.addFix(fixAt(4.0 * i));
    }
    expect(session.isTooShort, isTrue);
  });

  test('enough distance but under 30 s is still too short', () {
    session.start();
    for (var i = 1; i <= 60; i++) {
      session.addFix(fixAt(5.6 * i)); // clock never advances
    }
    expect(session.distanceMeters, greaterThan(50));
    expect(session.elapsedSeconds, 0);
    expect(session.isTooShort, isTrue);
  });

  test('pace is unknown until 50 m have been covered', () {
    session.start();
    clock.advance(10);
    expect(session.avgPaceSecPerKm, isNull);
  });

  test('finish stops the clock and ignores later fixes', () {
    session.start();
    runStraight(fixes: 30);
    session.finish();
    final distance = session.distanceMeters;
    final elapsed = session.elapsedSeconds;
    clock.advance(100);
    session.addFix(fixAt(1000));
    expect(session.state, SessionState.finished);
    expect(session.endedAt, isNotNull);
    expect(session.distanceMeters, distance);
    expect(session.elapsedSeconds, elapsed);
  });

  group('km splits', () {
    test('one full km is split with an interpolated time', () {
      session.start();
      for (var i = 1; i <= 200; i++) {
        clock.advance(2);
        session.addFix(fixAt(5.6 * i)); // 2.8 m/s
      }
      session.finish();
      expect(session.splitSeconds.length, 1);
      expect(session.splitSeconds.first, closeTo(364, 8));
      expect(session.distanceMeters, closeTo(1113.1, 6));
    });

    test('splits follow the pace of each kilometre', () {
      session.start();
      var x = 0.0;
      for (var i = 0; i < 200; i++) {
        x += 5; // 2.5 m/s
        clock.advance(2);
        session.addFix(fixAt(x));
      }
      for (var i = 0; i < 150; i++) {
        x += 7; // 3.5 m/s
        clock.advance(2);
        session.addFix(fixAt(x));
      }
      session.finish();
      expect(session.splitSeconds.length, 2);
      expect(session.splitSeconds[0], closeTo(406, 8));
      expect(session.splitSeconds[1], closeTo(286, 8));
    });

    test('paused time is not part of a split', () {
      session.start();
      var x = 0.0;
      for (var i = 1; i <= 100; i++) {
        x += 5.6;
        clock.advance(2);
        session.addFix(fixAt(x));
      }
      session.pause();
      for (var i = 0; i < 30; i++) {
        x += 5.6;
        clock.advance(2);
        session.addFix(fixAt(x)); // ignored while paused
      }
      session.resume();
      for (var i = 0; i < 120; i++) {
        x += 5.6;
        clock.advance(2);
        session.addFix(fixAt(x));
      }
      session.finish();
      expect(session.splitSeconds.length, 1);
      expect(session.splitSeconds.first, closeTo(366, 8));
      expect(session.elapsedSeconds, 440);
    });

    test('a run under 1 km has no full split', () {
      session.start();
      runStraight();
      session.finish();
      expect(session.splitSeconds, isEmpty);
    });
  });

  group('GPS interruptions', () {
    test('the longest gap between fixes is recorded', () {
      session.start();
      for (var i = 1; i <= 20; i++) {
        clock.advance(2);
        session.addFix(fixAt(5.6 * i));
      }
      clock.advance(142);
      session.addFix(fixAt(5.6 * 21));
      expect(session.maxGapSeconds, 142);
    });

    test('a gap still open when the run finishes is counted', () {
      session.start();
      for (var i = 1; i <= 10; i++) {
        clock.advance(2);
        session.addFix(fixAt(5.6 * i));
      }
      clock.advance(100);
      session.finish();
      expect(session.maxGapSeconds, 100);
    });

    test('time before the first fix counts as a gap', () {
      session.start();
      clock.advance(30);
      session.addFix(fixAt(5));
      expect(session.maxGapSeconds, 30);
    });

    test('paused time is not a gap', () {
      session.start();
      for (var i = 1; i <= 10; i++) {
        clock.advance(2);
        session.addFix(fixAt(5.6 * i));
      }
      session.pause();
      clock.advance(200);
      session.resume();
      clock.advance(2);
      session.addFix(fixAt(100));
      expect(session.maxGapSeconds, 2);
    });

    test('seconds since the last fix are reported while running', () {
      session.start();
      clock.advance(2);
      session.addFix(fixAt(5));
      clock.advance(25);
      expect(session.secondsSinceLastFix, 25);
    });
  });
}
