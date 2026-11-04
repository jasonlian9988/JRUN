import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/leaderboard_rules.dart';
import 'package:JRun/models/leaderboard_entry.dart';
import 'package:JRun/utils/rank_format.dart';

LeaderboardEntry e(String uid, String name, double km) =>
    LeaderboardEntry(uid: uid, displayName: name, totalDistanceKm: km);

void main() {
  group('LeaderboardEntry.fromMap', () {
    test('reads a normal document', () {
      final x = LeaderboardEntry.fromMap(
          'u1', {'displayName': ' Mei Ling ', 'totalDistanceKm': 12});
      expect(x.uid, 'u1');
      expect(x.displayName, 'Mei Ling');
      expect(x.totalDistanceKm, 12.0);
    });

    test('tolerates missing or wrongly typed fields', () {
      final x = LeaderboardEntry.fromMap(
          'u2', {'displayName': 5, 'totalDistanceKm': '7'});
      expect(x.displayName, '');
      expect(x.totalDistanceKm, 0);
      expect(LeaderboardEntry.fromMap('u3', {}).totalDistanceKm, 0);
    });
  });

  group('rankEntries', () {
    test('sorts by distance, most first, ranks from 1', () {
      final r = rankEntries([e('a', 'A', 5), e('b', 'B', 12.5), e('c', 'C', 8)]);
      expect(r.map((x) => x.uid), ['b', 'c', 'a']);
      expect(r.map((x) => x.rank), [1, 2, 3]);
    });

    test('equal totals share a rank and the next rank skips', () {
      final r = rankEntries(
          [e('a', 'A', 10), e('b', 'B', 8), e('c', 'C', 8), e('d', 'D', 3)]);
      expect(r.map((x) => x.rank), [1, 2, 2, 4]);
    });

    test('ties are ordered by name then uid (stable between reads)', () {
      final r = rankEntries(
          [e('z', 'bob', 5), e('y', 'Alice', 5), e('x', 'alice', 5)]);
      expect(r.map((x) => x.uid), ['x', 'y', 'z']);
      expect(r.map((x) => x.rank), [1, 1, 1]);
    });

    test('drops zero, negative and non-finite totals', () {
      final r = rankEntries([
        e('a', 'A', 0),
        e('b', 'B', -3),
        e('c', 'C', double.nan),
        e('d', 'D', double.infinity),
        e('e', 'E', 2),
      ]);
      expect(r.map((x) => x.uid), ['e']);
    });

    test('keeps at most the limit', () {
      final many = [for (var i = 1; i <= 60; i++) e('u$i', 'U$i', i.toDouble())];
      final r = rankEntries(many);
      expect(r.length, leaderboardLimit);
      expect(r.first.uid, 'u60');
      expect(r.last.rank, 50);
      expect(rankEntries(many, limit: 3).length, 3);
    });

    test('empty input gives an empty list', () {
      expect(rankEntries(const []), isEmpty);
    });
  });

  test('rankFromCountAhead', () {
    expect(rankFromCountAhead(0), 1);
    expect(rankFromCountAhead(63), 64);
    expect(rankFromCountAhead(-5), 1);
  });

  group('weekInfoFor (Malaysia time, ISO weeks)', () {
    test('a Wednesday', () {
      final w = weekInfoFor(DateTime.utc(2026, 10, 28, 4, 15));
      expect(w.id, '2026-W44');
      expect(weekRangeLabel(w), '26 Oct - 1 Nov');
      expect(w.daysUntilReset, 5);
    });

    test('Monday 00:00 Malaysia (Sunday 16:00 UTC) starts the new week', () {
      final before = weekInfoFor(DateTime.utc(2026, 11, 1, 15, 59));
      final after = weekInfoFor(DateTime.utc(2026, 11, 1, 16, 0));
      expect(before.id, '2026-W44');
      expect(before.daysUntilReset, 1);
      expect(after.id, '2026-W45');
      expect(weekRangeLabel(after), '2 Nov - 8 Nov');
      expect(after.daysUntilReset, 7);
    });

    test('year boundary: 2026 has 53 weeks', () {
      final w = weekInfoFor(DateTime.utc(2027, 1, 2, 10));
      expect(w.id, '2026-W53');
      expect(weekRangeLabel(w), '28 Dec - 3 Jan');
    });

    test('id matches weekIdFor used when a run is saved', () {
      // The leaderboard path written by ActivityRepository uses weekIdFor.
      final now = DateTime.utc(2026, 3, 4, 9);
      expect(weekInfoFor(now).id, '2026-W10');
    });
  });

  group('medalForRank', () {
    test('ranks 1, 2 and 3 are gold, silver and bronze', () {
      expect(medalForRank(1), RankMedal.gold);
      expect(medalForRank(2), RankMedal.silver);
      expect(medalForRank(3), RankMedal.bronze);
    });

    test('no medal below the podium or for impossible ranks', () {
      for (final rank in [4, 5, 50, 0, -1]) {
        expect(medalForRank(rank), isNull, reason: 'rank $rank');
      }
    });

    test('depends on the rank value, not the list position (ties)', () {
      // 1, 2, 3, 3, 5: the two bronze runners share the medal, the fifth
      // row (position 5, rank 5) gets none.
      final rows = rankEntries([
        e('a', 'A', 20),
        e('b', 'B', 15),
        e('c', 'C', 10),
        e('d', 'D', 10),
        e('f', 'F', 4),
      ]);
      expect(rows.map((r) => r.rank), [1, 2, 3, 3, 5]);
      expect(rows.map((r) => medalForRank(r.rank)), [
        RankMedal.gold,
        RankMedal.silver,
        RankMedal.bronze,
        RankMedal.bronze,
        null,
      ]);
    });
  });

  group('rankBarFraction', () {
    test('the leader is a full bar', () {
      expect(rankBarFraction(20, 20), 1.0);
    });

    test('half of the leader', () {
      expect(rankBarFraction(10, 20), 0.5);
    });

    test('equal totals (shared rank 1) are both full', () {
      expect(rankBarFraction(7.5, 7.5), 1.0);
    });

    test('a total above the leader clamps to 1.0', () {
      expect(rankBarFraction(25, 20), 1.0);
    });

    test('no bar at all when the leader total is 0, negative or not finite',
        () {
      expect(rankBarFraction(5, 0), isNull);
      expect(rankBarFraction(5, -3), isNull);
      expect(rankBarFraction(5, double.nan), isNull);
      expect(rankBarFraction(5, double.infinity), isNull);
    });

    test('a bad total of the row itself gives an empty bar', () {
      expect(rankBarFraction(double.nan, 20), 0.0);
      expect(rankBarFraction(-4, 20), 0.0);
      expect(rankBarFraction(0, 20), 0.0);
      expect(rankBarFraction(double.infinity, 20), 0.0);
    });
  });

  group('previousWeekId', () {
    test('a normal week', () {
      // Wed 28 Oct 2026 is 2026-W44.
      expect(previousWeekId(DateTime.utc(2026, 10, 28, 4)), '2026-W43');
    });

    test('2027-W01 is preceded by 2026-W53 (2026 has 53 ISO weeks)', () {
      // Monday 4 Jan 2027, 00:00 Malaysia = Sunday 3 Jan 16:00 UTC.
      expect(weekInfoFor(DateTime.utc(2027, 1, 3, 16)).id, '2027-W01');
      expect(previousWeekId(DateTime.utc(2027, 1, 3, 16)), '2026-W53');
      expect(previousWeekId(DateTime.utc(2027, 1, 11, 12)), '2027-W01');
    });

    test('2026-W01 (29 Dec - 4 Jan) is preceded by 2025-W52', () {
      expect(weekInfoFor(DateTime.utc(2026, 1, 1, 4)).id, '2026-W01');
      expect(previousWeekId(DateTime.utc(2026, 1, 1, 4)), '2025-W52');
      expect(previousWeekId(DateTime.utc(2026, 1, 4, 10)), '2025-W52');
    });

    test('2026-01-05 is a Monday of 2026-W02, so last week is 2026-W01', () {
      expect(weekInfoFor(DateTime.utc(2026, 1, 5, 4)).id, '2026-W02');
      expect(previousWeekId(DateTime.utc(2026, 1, 5, 4)), '2026-W01');
    });

    test('uses Malaysia time at the week boundary', () {
      // Sunday 1 Nov 2026 23:59 Malaysia is still W44, so last week is W43;
      // one minute later (Monday) it is W45 and last week is W44.
      expect(previousWeekId(DateTime.utc(2026, 11, 1, 15, 59)), '2026-W43');
      expect(previousWeekId(DateTime.utc(2026, 11, 1, 16, 0)), '2026-W44');
    });
  });

  group('labels', () {
    test('resetLabel', () {
      expect(resetLabel(7), 'Resets in 7 days');
      expect(resetLabel(2), 'Resets in 2 days');
      expect(resetLabel(1), 'Resets tomorrow');
    });

    test('rankBadgeLabel', () {
      expect(rankBadgeLabel(1), 'Gold medal, rank 1');
      expect(rankBadgeLabel(2), 'Silver medal, rank 2');
      expect(rankBadgeLabel(3), 'Bronze medal, rank 3');
      expect(rankBadgeLabel(4), 'Rank 4');
      expect(rankBadgeLabel(50), 'Rank 50');
    });

    test('initialsFor', () {
      expect(initialsFor('Mei Ling'), 'ML');
      expect(initialsFor('aiman'), 'A');
      expect(initialsFor('  Ahmad  bin Abdullah '), 'AB');
      expect(initialsFor(''), '?');
      expect(initialsFor('   '), '?');
    });
  });
}
