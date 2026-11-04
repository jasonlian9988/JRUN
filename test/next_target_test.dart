import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/leaderboard_rules.dart';
import 'package:JRun/models/leaderboard_entry.dart';
import 'package:JRun/utils/rank_format.dart';

LeaderboardEntry e(String uid, String name, double km) =>
    LeaderboardEntry(uid: uid, displayName: name, totalDistanceKm: km);

/// Rows ranked like the Rank tab does ("1, 2, 2, 4").
List<RankedEntry> rows(List<LeaderboardEntry> entries, {int limit = 50}) =>
    rankEntries(entries, limit: limit);

OwnStanding own(LeaderboardEntry entry, List<RankedEntry> list) {
  final i = list.indexWhere((r) => r.uid == entry.uid);
  return OwnStanding(
    entry: entry,
    rank: i >= 0 ? list[i].rank : 99,
    inTopList: i >= 0,
  );
}

Matcher chase(double gap, int rank) => isA<Chase>()
    .having((c) => c.gapKm, 'gapKm', closeTo(gap, 1e-9))
    .having((c) => c.targetRank, 'targetRank', rank);

Matcher leading(double? lead) => isA<Leading>().having(
    (l) => l.leadKm, 'leadKm', lead == null ? isNull : closeTo(lead, 1e-9));

void main() {
  group('nextTargetFor: rank 1', () {
    test('alone in the list: in the lead, nobody below', () {
      final me = e('me', 'Me', 10);
      final list = rows([me]);
      expect(nextTargetFor(list, own(me, list)), leading(null));
    });

    test('with someone below: lead over the nearest smaller total', () {
      final me = e('me', 'Me', 10);
      final list = rows([me, e('b', 'B', 7.5), e('c', 'C', 1)]);
      expect(nextTargetFor(list, own(me, list)), leading(2.5));
    });

    test('two tied at rank 1: both are leading, lead is over the next total',
        () {
      final a = e('a', 'A', 10);
      final me = e('me', 'Me', 10);
      final list = rows([a, me, e('c', 'C', 8)]);
      expect(list.map((r) => r.rank), [1, 1, 3]);
      expect(nextTargetFor(list, own(me, list)), leading(2));
      expect(nextTargetFor(list, own(a, list)), leading(2));
    });

    test('everybody tied: in the lead, nobody strictly below', () {
      final me = e('me', 'Me', 5);
      final list = rows([e('a', 'A', 5), me]);
      expect(nextTargetFor(list, own(me, list)), leading(null));
    });
  });

  group('nextTargetFor: chasing', () {
    test('clear leader above', () {
      final me = e('me', 'Me', 12);
      final list = rows([e('a', 'A', 20), me, e('b', 'B', 3)]);
      expect(nextTargetFor(list, own(me, list)), chase(8, 1));
    });

    test('tie in the middle: rank 4 chases the total of rank 2', () {
      final a = e('a', 'A', 20);
      final b = e('b', 'B', 15);
      final c = e('c', 'C', 15);
      final me = e('me', 'Me', 10);
      final list = rows([a, b, c, me]);
      expect(list.map((r) => r.rank), [1, 2, 2, 4]);
      expect(nextTargetFor(list, own(me, list)), chase(5, 2));
      // Someone who shares rank 2 chases rank 1, not the other rank 2.
      expect(nextTargetFor(list, own(b, list)), chase(5, 1));
      expect(nextTargetFor(list, own(c, list)), chase(5, 1));
    });

    test('equal to the entry above: they share a rank, so no chase on them',
        () {
      final me = e('me', 'Me', 15);
      final list = rows([e('a', 'A', 20), e('b', 'B', 15), me]);
      expect(list.map((r) => r.rank), [1, 2, 2]);
      expect(nextTargetFor(list, own(me, list)), chase(5, 1));
    });
  });

  group('nextTargetFor: outside the top list', () {
    test('gap to the last entry of a full list', () {
      final full = rows([e('a', 'A', 20), e('b', 'B', 15), e('c', 'C', 10)],
          limit: 3);
      final me = e('me', 'Me', 7);
      final t = nextTargetFor(
          full, OwnStanding(entry: me, rank: 5, inTopList: false),
          limit: 3);
      expect(
        t,
        isA<ChaseTopList>()
            .having((c) => c.gapKm, 'gapKm', closeTo(3, 1e-9))
            .having((c) => c.limit, 'limit', 3),
      );
    });

    test('a list that is not full gives no target', () {
      final list = rows([e('a', 'A', 20)]);
      final me = e('me', 'Me', 7);
      expect(
        nextTargetFor(list, OwnStanding(entry: me, rank: 2, inTopList: false)),
        isA<NoTarget>(),
      );
    });

    test('same total as the last entry: gap 0, never negative', () {
      final full = rows([e('a', 'A', 20), e('b', 'B', 10)], limit: 2);
      final me = e('zed', 'Zed', 10);
      final t = nextTargetFor(
          full, OwnStanding(entry: me, rank: 2, inTopList: false),
          limit: 2);
      expect(t, isA<ChaseTopList>().having((c) => c.gapKm, 'gapKm', 0));
    });
  });

  group('nextTargetFor: no target', () {
    test('no own result', () {
      final list = rows([e('a', 'A', 5)]);
      expect(nextTargetFor(list, null), isA<NoTarget>());
    });

    test('total 0', () {
      final me = e('me', 'Me', 0);
      final list = rows([e('a', 'A', 5)]);
      expect(
        nextTargetFor(list, OwnStanding(entry: me, rank: 1, inTopList: true)),
        isA<NoTarget>(),
      );
    });

    test('empty list', () {
      final me = e('me', 'Me', 3);
      expect(
        nextTargetFor(
            const [], OwnStanding(entry: me, rank: 1, inTopList: false)),
        isA<NoTarget>(),
      );
    });

    test('rank unavailable (offline)', () {
      final list = rows([e('a', 'A', 5)]);
      final me = e('me', 'Me', 3);
      expect(
        nextTargetFor(
            list, OwnStanding(entry: me, rank: null, inTopList: false)),
        isA<NoTarget>(),
      );
    });
  });

  group('gap rounding (always up to 0.1 km)', () {
    test('examples', () {
      expect(formatGapKm(0.04), '0.1');
      expect(formatGapKm(2.30), '2.3');
      expect(formatGapKm(2.31), '2.4');
      expect(formatGapKm(0.1), '0.1');
      expect(formatGapKm(12), '12.0');
    });

    test('float noise does not push to the next tenth', () {
      expect(formatGapKm(22.3 - 20.0), '2.3'); // 2.3000000000000007
      expect(formatGapKm(1.1), '1.1'); // 1.1 * 10 = 11.000000000000002
    });

    test('a gap that is behind at all never shows 0.0', () {
      expect(formatGapKm(1e-15), '0.1');
    });

    test('no gap is 0.0', () {
      expect(formatGapKm(0), '0.0');
    });
  });

  group('nextTargetText', () {
    test('chase', () {
      expect(nextTargetText(const Chase(2.3, 4)), '2.3 km to reach #4');
      expect(nextTargetText(const Chase(0.04, 2)), '0.1 km to reach #2');
    });

    test('leading', () {
      expect(nextTargetText(const Leading(1.2)), 'You lead by 1.2 km');
      expect(nextTargetText(const Leading(null)), "You're in the lead");
    });

    test('top list uses the real limit', () {
      expect(nextTargetText(const ChaseTopList(3.5, 50)),
          '3.5 km to reach the top 50');
      expect(nextTargetText(const ChaseTopList(3.5, 20)),
          '3.5 km to reach the top 20');
      expect(nextTargetText(const ChaseTopList(0, 50)),
          'Tied with the top 50 cut-off');
    });

    test('no target: no text', () {
      expect(nextTargetText(const NoTarget()), isNull);
    });
  });

  group('lastWeekText', () {
    test('rank and distance', () {
      expect(lastWeekText(const LastWeekResult(totalKm: 12.4, rank: 3)),
          'Last week: #3 · 12.40 km');
    });

    test('rank unknown (offline)', () {
      expect(lastWeekText(const LastWeekResult(totalKm: 12.4, rank: null)),
          'Last week: 12.40 km');
    });

    test('no runs', () {
      expect(lastWeekText(null), 'Last week: no runs');
    });
  });
}
