import 'package:flutter_test/flutter_test.dart';
import 'package:JRun/domain/leaderboard_rules.dart';
import 'package:JRun/models/leaderboard_entry.dart';
import 'package:JRun/repositories/leaderboard_repository.dart';
import 'package:JRun/viewmodels/rank_viewmodel.dart';

LeaderboardEntry e(String uid, String name, double km) =>
    LeaderboardEntry(uid: uid, displayName: name, totalDistanceKm: km);

class FakeSource implements LeaderboardSource {
  List<LeaderboardEntry> top = [];
  LeaderboardEntry? mine;
  int ahead = 0;
  bool failTop = false;
  bool failCount = false;
  int topCalls = 0;
  int countCalls = 0;
  String? lastWeek;

  /// The week `mine` belongs to; any other week reads from [byWeek].
  String currentWeek = '2026-W44';

  /// Own entry (or null = no run) per other week, e.g. last week.
  final Map<String, LeaderboardEntry?> byWeek = {};
  final Map<String, int> aheadByWeek = {};
  final Set<String> failEntryFor = {};
  final Set<String> failCountFor = {};
  final Map<String, int> entryCalls = {};
  final Map<String, int> countCallsByWeek = {};

  @override
  Future<List<LeaderboardEntry>> topEntries(String weekId,
      {int limit = 50}) async {
    topCalls++;
    lastWeek = weekId;
    if (failTop) throw Exception('offline');
    return top;
  }

  @override
  Future<LeaderboardEntry?> entryFor(String weekId, String uid) async {
    entryCalls[weekId] = (entryCalls[weekId] ?? 0) + 1;
    if (failEntryFor.contains(weekId)) throw Exception('offline');
    return weekId == currentWeek ? mine : byWeek[weekId];
  }

  @override
  Future<int> countAhead(String weekId, double totalKm) async {
    countCalls++;
    countCallsByWeek[weekId] = (countCallsByWeek[weekId] ?? 0) + 1;
    if (failCount || failCountFor.contains(weekId)) {
      throw Exception('offline');
    }
    return aheadByWeek[weekId] ?? ahead;
  }
}

void main() {
  // Wednesday 28 Oct 2026, 12:00 Malaysia time.
  var now = DateTime.utc(2026, 10, 28, 4);
  late FakeSource src;
  RankViewModel make() =>
      RankViewModel(uid: 'me', source: src, clock: () => now);

  setUp(() {
    now = DateTime.utc(2026, 10, 28, 4);
    src = FakeSource();
  });

  test('starts loading with the current week', () {
    final vm = make();
    expect(vm.status, RankStatus.loading);
    expect(vm.week.id, '2026-W44');
    expect(vm.hasData, isFalse);
  });

  test('empty week: ready and isEmpty, no own result', () async {
    final vm = make();
    await vm.load();
    expect(vm.status, RankStatus.ready);
    expect(vm.isEmpty, isTrue);
    expect(vm.own, isNull);
    expect(src.lastWeek, '2026-W44');
  });

  test('runner inside the top list: rank comes from the list, no count query',
      () async {
    src.top = [e('a', 'A', 20), e('me', 'Me', 12), e('b', 'B', 3)];
    src.mine = e('me', 'Me', 12);
    final vm = make();
    await vm.load();
    expect(vm.rows.map((r) => r.uid), ['a', 'me', 'b']);
    expect(vm.own!.rank, 2);
    expect(vm.own!.inTopList, isTrue);
    expect(src.countCalls, 0);
  });

  test('runner outside the list: rank = count ahead + 1', () async {
    src.top = [e('a', 'A', 20)];
    src.mine = e('me', 'Me', 5.8);
    src.ahead = 63;
    final vm = make();
    await vm.load();
    expect(vm.own!.rank, 64);
    expect(vm.own!.inTopList, isFalse);
    expect(src.countCalls, 1);
  });

  test('count query fails (offline): total kept, rank null', () async {
    src.top = [e('a', 'A', 20)];
    src.mine = e('me', 'Me', 5.8);
    src.failCount = true;
    final vm = make();
    await vm.load();
    expect(vm.status, RankStatus.ready);
    expect(vm.own!.rank, isNull);
    expect(vm.own!.entry.totalDistanceKm, 5.8);
  });

  test('own entry with zero total counts as not ranked', () async {
    src.top = [e('a', 'A', 20)];
    src.mine = e('me', 'Me', 0);
    final vm = make();
    await vm.load();
    expect(vm.own, isNull);
  });

  test('first load fails: error status; retry succeeds', () async {
    src.failTop = true;
    final vm = make();
    await vm.load();
    expect(vm.status, RankStatus.error);
    expect(vm.error, isNotNull);

    src.failTop = false;
    src.top = [e('a', 'A', 1)];
    await vm.load(force: true);
    expect(vm.status, RankStatus.ready);
    expect(vm.error, isNull);
    expect(vm.rows.length, 1);
  });

  test('refresh fails after data: old data kept, error flag set', () async {
    src.top = [e('a', 'A', 1)];
    final vm = make();
    await vm.load();
    src.failTop = true;
    await vm.load(force: true);
    expect(vm.status, RankStatus.ready);
    expect(vm.rows.length, 1);
    expect(vm.error, isNotNull);
  });

  test('automatic reloads inside the gap are skipped, forced ones are not',
      () async {
    final vm = make();
    await vm.load();
    await vm.load();
    expect(src.topCalls, 1);

    now = now.add(const Duration(seconds: 21));
    await vm.load();
    expect(src.topCalls, 2);

    await vm.load(force: true);
    expect(src.topCalls, 3);
  });

  test('a new week is picked up on the next load', () async {
    final vm = make();
    await vm.load();
    expect(vm.week.id, '2026-W44');
    now = DateTime.utc(2026, 11, 1, 16, 1); // Monday 00:01 Malaysia
    await vm.load(force: true);
    expect(vm.week.id, '2026-W45');
    expect(src.lastWeek, '2026-W45');
  });

  test('notifies listeners and survives dispose during a load', () async {
    final vm = make();
    var calls = 0;
    vm.addListener(() => calls++);
    await vm.load();
    expect(calls, greaterThan(0));

    final vm2 = make();
    final pending = vm2.load();
    vm2.dispose();
    await pending; // must not throw
  });

  group('last week', () {
    test('loads once and is cached', () async {
      src.byWeek['2026-W43'] = e('me', 'Me', 12.4);
      src.aheadByWeek['2026-W43'] = 2;
      final vm = make();
      await vm.load();
      expect(vm.lastWeekLoaded, isTrue);
      expect(vm.lastWeek!.totalKm, 12.4);
      expect(vm.lastWeek!.rank, 3);
      expect(src.entryCalls['2026-W43'], 1);
      expect(src.countCallsByWeek['2026-W43'], 1);

      await vm.load(force: true);
      now = now.add(const Duration(minutes: 5));
      await vm.load(force: true);
      expect(src.entryCalls['2026-W43'], 1);
      expect(src.countCallsByWeek['2026-W43'], 1);
    });

    test('no entry last week: loaded, with no result ("no runs")', () async {
      final vm = make();
      await vm.load();
      expect(vm.lastWeekLoaded, isTrue);
      expect(vm.lastWeek, isNull);
      expect(src.countCallsByWeek['2026-W43'], isNull);
    });

    test('an entry with a zero total counts as no runs', () async {
      src.byWeek['2026-W43'] = e('me', 'Me', 0);
      final vm = make();
      await vm.load();
      expect(vm.lastWeekLoaded, isTrue);
      expect(vm.lastWeek, isNull);
    });

    test('a failed read leaves the current week untouched, then retries',
        () async {
      src.top = [e('a', 'A', 5)];
      src.failEntryFor.add('2026-W43');
      final vm = make();
      await vm.load();
      expect(vm.status, RankStatus.ready);
      expect(vm.error, isNull);
      expect(vm.rows.length, 1);
      expect(vm.lastWeekLoaded, isFalse);
      expect(vm.lastWeek, isNull);

      src.failEntryFor.clear();
      src.byWeek['2026-W43'] = e('me', 'Me', 3);
      now = now.add(const Duration(seconds: 21));
      await vm.load();
      expect(vm.lastWeekLoaded, isTrue);
      expect(vm.lastWeek!.rank, 1);
      expect(src.entryCalls['2026-W43'], 2);
    });

    test('offline rank: total kept, rank null, count retried later', () async {
      src.byWeek['2026-W43'] = e('me', 'Me', 12.4);
      src.failCountFor.add('2026-W43');
      final vm = make();
      await vm.load();
      expect(vm.status, RankStatus.ready);
      expect(vm.lastWeekLoaded, isTrue);
      expect(vm.lastWeek!.totalKm, 12.4);
      expect(vm.lastWeek!.rank, isNull);

      src.failCountFor.clear();
      src.aheadByWeek['2026-W43'] = 0;
      await vm.load(force: true);
      expect(vm.lastWeek!.rank, 1);
      // Done now: no more reads.
      await vm.load(force: true);
      expect(src.countCallsByWeek['2026-W43'], 2);
    });

    test('a new week id loads last week again', () async {
      src.byWeek['2026-W43'] = e('me', 'Me', 12.4);
      src.byWeek['2026-W44'] = e('me', 'Me', 8);
      final vm = make();
      await vm.load();
      expect(vm.lastWeek!.totalKm, 12.4);

      now = DateTime.utc(2026, 11, 1, 16, 1); // Monday 00:01 Malaysia, W45
      src.currentWeek = '2026-W45';
      await vm.load(force: true);
      expect(vm.week.id, '2026-W45');
      expect(vm.lastWeek!.totalKm, 8);
      // W44 was read as "this week" before and as "last week" now; the old
      // last week (W43) is not read again.
      expect(src.entryCalls['2026-W44'], 2);
      expect(src.entryCalls['2026-W43'], 1);
    });

    test('does not use last week data as the current week', () async {
      src.byWeek['2026-W43'] = e('me', 'Me', 12.4);
      final vm = make();
      await vm.load();
      expect(vm.own, isNull);
      expect(vm.isEmpty, isTrue);
    });
  });

  group('next target', () {
    test('in the list: chase the runner above', () async {
      src.top = [e('a', 'A', 20), e('me', 'Me', 12), e('b', 'B', 3)];
      src.mine = e('me', 'Me', 12);
      final vm = make();
      await vm.load();
      final t = vm.nextTarget;
      expect(t, isA<Chase>());
      expect((t as Chase).gapKm, 8);
      expect(t.targetRank, 1);
    });

    test('no run this week: no target', () async {
      src.top = [e('a', 'A', 20)];
      final vm = make();
      await vm.load();
      expect(vm.nextTarget, isA<NoTarget>());
    });

    test('offline rank: no target', () async {
      src.top = [e('a', 'A', 20)];
      src.mine = e('me', 'Me', 5.8);
      src.failCount = true;
      final vm = make();
      await vm.load();
      expect(vm.nextTarget, isA<NoTarget>());
    });
  });
}
