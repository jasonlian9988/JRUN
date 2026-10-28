import 'dart:async';

import 'package:flutter/foundation.dart';
import '../domain/event_regions.dart';
import '../domain/event_rules.dart';
import '../models/running_event.dart';
import '../repositories/event_repository.dart';

/// State shared by the Events map and the Events list: the loaded events,
/// the selected region and the date range.
class EventsViewModel extends ChangeNotifier {
  EventsViewModel({EventRepository? repository, DateTime Function()? clock})
      : _repo = repository ?? EventRepository(),
        _clock = clock ?? DateTime.now {
    _todayKey = malaysiaDateKey(_clock());
  }

  final EventRepository _repo;
  final DateTime Function() _clock;

  StreamSubscription<List<RunningEvent>>? _sub;
  late String _todayKey;
  List<RunningEvent> _loaded = const [];
  EventDateRange _range = EventDateRange.any;
  String? _regionId;
  bool _loading = true;
  String? _error;
  bool _disposed = false;

  // Derived (see _recompute).
  List<RunningEvent> _upcoming = const [];
  Map<String, int> _counts = const {};
  List<RunningEvent> _events = const [];

  bool get loading => _loading;
  String? get error => _error;
  String get todayKey => _todayKey;
  EventDateRange get range => _range;
  EventRegion? get selectedRegion => regionById(_regionId);

  /// Events in the current date range, all regions.
  List<RunningEvent> get upcoming => _upcoming;

  /// Number of events per region id (date range applied).
  Map<String, int> get counts => _counts;

  /// Events for the current selection (region + date range), soonest first.
  List<RunningEvent> get events => _events;

  bool get hasActiveFilters =>
      _regionId != null || _range != EventDateRange.any;

  void start() => _subscribe();

  /// Selecting the already selected region clears the selection.
  void toggleRegion(String id) => selectRegion(_regionId == id ? null : id);

  void selectRegion(String? id) {
    if (id == _regionId) return;
    _regionId = id;
    _recompute();
    notifyListeners();
  }

  /// The range is applied on the device, so no new query is needed.
  void selectRange(EventDateRange r) {
    if (r == _range) return;
    _range = r;
    _recompute();
    notifyListeners();
  }

  void clearFilters() {
    _regionId = null;
    _range = EventDateRange.any;
    _recompute();
    notifyListeners();
  }

  /// Re-reads "today" (the app may have stayed open past midnight) and
  /// restarts the query.
  Future<void> refresh() async => _subscribe();

  void _subscribe() {
    _sub?.cancel();
    _todayKey = malaysiaDateKey(_clock());
    _loading = true;
    _error = null;
    _notify();
    _sub = _repo.watchUpcoming(fromDateKey: _todayKey).listen(
      (list) {
        _loaded = list;
        _loading = false;
        _error = null;
        _recompute();
        _notify();
      },
      onError: (Object e) {
        debugPrint('Events query failed: $e');
        _loading = false;
        _error = "Couldn't load events. Check your connection.";
        _notify();
      },
    );
  }

  void _recompute() {
    _upcoming = visibleEvents(
      _loaded,
      todayKey: _todayKey,
      withinDays: _range.days,
    );
    _counts = countByRegion(_upcoming);
    _events = eventsInRegion(_upcoming, selectedRegion);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
