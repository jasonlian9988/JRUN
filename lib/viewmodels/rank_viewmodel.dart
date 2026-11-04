import 'package:flutter/foundation.dart';
import '../domain/leaderboard_rules.dart';
import '../repositories/leaderboard_repository.dart';

enum RankStatus { loading, ready, error }

/// State of the Rank tab: this week's top list plus the signed-in
/// runner's own place (also when outside the top list).
class RankViewModel extends ChangeNotifier {
  RankViewModel({
    required this.uid,
    LeaderboardSource? source,
    DateTime Function()? clock,
    this.minRefreshGap = const Duration(seconds: 20),
  })  : _source = source ?? LeaderboardRepository(),
        _clock = clock ?? DateTime.now {
    _week = weekInfoFor(_clock());
  }

  final String uid;
  final LeaderboardSource _source;
  final DateTime Function() _clock;

  /// Automatic reloads (tab switches) closer together than this are skipped.
  /// Pull-to-refresh and "Try again" always reload.
  final Duration minRefreshGap;

  late WeekInfo _week;
  RankStatus _status = RankStatus.loading;
  List<RankedEntry> _rows = const [];
  OwnStanding? _own;
  String? _error;
  bool _hasData = false;
  DateTime? _lastLoaded;
  int _generation = 0;
  bool _disposed = false;

  // Last week never changes, so it is read once per week id. A failed read
  // (or a result without its rank) is tried again on the next load.
  String? _lastWeekId;
  bool _lastWeekLoaded = false;
  bool _lastWeekComplete = false;
  bool _lastWeekLoading = false;
  LastWeekResult? _lastWeek;

  RankStatus get status => _status;
  WeekInfo get week => _week;
  List<RankedEntry> get rows => _rows;

  /// Null when the runner has no distance this week.
  OwnStanding? get own => _own;

  /// Set when the last load failed. With data on screen it only means
  /// "could not refresh"; without data it is the error screen.
  String? get error => _error;

  bool get hasData => _hasData;

  /// Total of the rank-1 entry: the 100% of the bars under the rows. Null when
  /// there is no list.
  double? get leaderTotalKm => _rows.isEmpty ? null : _rows.first.totalDistanceKm;

  /// The one line about the next rank to aim for (see [nextTargetFor]).
  NextTarget get nextTarget => nextTargetFor(_rows, _own);

  /// True once last week was read successfully (also when the runner had no
  /// run). Until then, and after a failed read, the screen shows nothing.
  bool get lastWeekLoaded => _lastWeekLoaded;

  /// Last week's result; null with [lastWeekLoaded] means "no runs".
  LastWeekResult? get lastWeek => _lastWeek;

  /// Nobody has a positive total this week.
  bool get isEmpty => _hasData && _rows.isEmpty;

  Future<void> load({bool force = false}) async {
    final last = _lastLoaded;
    if (!force &&
        last != null &&
        _clock().difference(last) < minRefreshGap) {
      return;
    }

    final generation = ++_generation;
    final week = weekInfoFor(_clock());
    if (!_hasData) {
      _status = RankStatus.loading;
      _error = null;
      _notify();
    }

    try {
      final topFuture = _source.topEntries(week.id, limit: leaderboardLimit);
      final mineFuture = _source.entryFor(week.id, uid);
      final (top, mine) = await (topFuture, mineFuture).wait;

      final rows = rankEntries(top);
      OwnStanding? own;
      if (mine != null &&
          mine.totalDistanceKm.isFinite &&
          mine.totalDistanceKm > 0) {
        final index = rows.indexWhere((r) => r.uid == uid);
        if (index >= 0) {
          own = OwnStanding(
              entry: mine, rank: rows[index].rank, inTopList: true);
        } else {
          int? rank;
          try {
            rank = rankFromCountAhead(
                await _source.countAhead(week.id, mine.totalDistanceKm));
          } catch (_) {
            rank = null; // offline: keep the total, hide the number
          }
          own = OwnStanding(entry: mine, rank: rank, inTopList: false);
        }
      }

      if (generation != _generation) return; // a newer load took over
      _week = week;
      _rows = rows;
      _own = own;
      _hasData = true;
      _error = null;
      _status = RankStatus.ready;
      _lastLoaded = _clock();
    } catch (e) {
      if (generation != _generation) return;
      _error = 'Could not load the ranking.';
      _status = _hasData ? RankStatus.ready : RankStatus.error;
      _notify();
      return;
    }
    _notify();
    await _loadLastWeek();
  }

  /// Own result for the previous week: one `get` and (when there was a run)
  /// one `count()`. Its failure never touches the current week's state.
  Future<void> _loadLastWeek() async {
    if (_lastWeekLoading) return;
    final id = previousWeekId(_clock());
    if (id == _lastWeekId && _lastWeekComplete) return;
    if (id != _lastWeekId) {
      _lastWeekId = id;
      _lastWeek = null;
      _lastWeekLoaded = false;
      _lastWeekComplete = false;
    }

    _lastWeekLoading = true;
    try {
      final entry = await _source.entryFor(id, uid);
      final total = entry?.totalDistanceKm;
      if (total == null || !total.isFinite || total <= 0) {
        _lastWeek = null;
        _lastWeekComplete = true;
      } else {
        int? rank;
        try {
          rank = rankFromCountAhead(await _source.countAhead(id, total));
          _lastWeekComplete = true;
        } catch (_) {
          _lastWeekComplete = false; // offline: show the total, retry later
        }
        _lastWeek = LastWeekResult(totalKm: total, rank: rank);
      }
      _lastWeekLoaded = true;
    } catch (_) {
      // Keep whatever we had; nothing is shown for a week never read.
    } finally {
      _lastWeekLoading = false;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
