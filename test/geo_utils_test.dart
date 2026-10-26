import 'package:JRun/domain/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('haversineMeters', () {
    test('same point is zero', () {
      expect(haversineMeters(3.1436, 101.6882, 3.1436, 101.6882), 0);
    });

    test('one degree of latitude is about 111.2 km', () {
      expect(haversineMeters(0, 0, 1, 0), closeTo(111195, 150));
    });

    test('0.001 degree of longitude near Kuala Lumpur is about 111 m', () {
      expect(
        haversineMeters(3.1436, 101.6882, 3.1436, 101.6892),
        closeTo(111.03, 0.5),
      );
    });

    test('is symmetric', () {
      final ab = haversineMeters(3.14, 101.68, 3.15, 101.70);
      final ba = haversineMeters(3.15, 101.70, 3.14, 101.68);
      expect(ab, closeTo(ba, 1e-6));
    });
  });

  group('weekIdFor (Malaysia time, ISO weeks starting Monday)', () {
    test('a Wednesday in week 43', () {
      expect(weekIdFor(DateTime.utc(2026, 10, 21, 8)), '2026-W43');
    });

    test('Sunday 23:30 in Malaysia is still week 43', () {
      // 2026-10-25 15:30 UTC = 23:30 Sunday in UTC+8
      expect(weekIdFor(DateTime.utc(2026, 10, 25, 15, 30)), '2026-W43');
    });

    test('Monday 00:30 in Malaysia is already week 44', () {
      // 2026-10-25 16:30 UTC = 00:30 Monday in UTC+8
      expect(weekIdFor(DateTime.utc(2026, 10, 25, 16, 30)), '2026-W44');
    });

    test('1 Jan 2027 (Malaysia) belongs to 2026-W53', () {
      expect(weekIdFor(DateTime.utc(2026, 12, 31, 16, 30)), '2026-W53');
    });

    test('4 Jan 2027 (Malaysia) is 2027-W01', () {
      expect(weekIdFor(DateTime.utc(2027, 1, 3, 16, 30)), '2027-W01');
    });
  });
}
