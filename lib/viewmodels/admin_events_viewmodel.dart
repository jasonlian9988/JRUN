import 'package:flutter/foundation.dart';
import '../domain/event_rules.dart';
import '../models/running_event.dart';
import '../repositories/event_admin_repository.dart';

/// Filter chips of the "Manage events" list, by the STORED status (the value
/// the admin sets), not by what runners see after a deadline.
enum AdminEventFilter {
  all('All', null),
  open('Open', EventStatus.open),
  closed('Closed', EventStatus.closed),
  cancelled('Cancelled', EventStatus.cancelled);

  const AdminEventFilter(this.label, this.status);

  final String label;

  /// Null = every status.
  final EventStatus? status;
}

enum AdminEventsState { loading, error, loaded }

/// State of the "Manage events" screen: every event (past ones too), the
/// selected filter, loading and error.
class AdminEventsViewModel extends ChangeNotifier {
  AdminEventsViewModel({
    EventAdminSource? repository,
    DateTime Function()? clock,
  })  : repository = repository ?? EventAdminRepository(),
        _clock = clock ?? DateTime.now;

  /// Also handed to the event form, so list and form use the same source.
  final EventAdminSource repository;
  final DateTime Function() _clock;

  List<RunningEvent> _all = const [];
  AdminEventFilter _filter = AdminEventFilter.all;
  AdminEventsState _state = AdminEventsState.loading;
  bool _disposed = false;

  AdminEventsState get state => _state;
  AdminEventFilter get filter => _filter;

  /// Every loaded event, the latest race day first.
  List<RunningEvent> get all => _all;

  /// The events of the selected filter, in the same order.
  List<RunningEvent> get events {
    final status = _filter.status;
    return status == null
        ? _all
        : _all.where((e) => e.status == status).toList();
  }

  String get todayKey => malaysiaDateKey(_clock());

  /// The race day is over.
  bool isPast(RunningEvent e) => isPastEventDate(e.date, todayKey);

  /// Stored as open, but runners already see "Registration closed" because
  /// the deadline has passed.
  bool deadlinePassed(RunningEvent e) =>
      e.status == EventStatus.open &&
      e.registrationOn(todayKey) == RegistrationState.closed;

  void selectFilter(AdminEventFilter filter) {
    if (filter == _filter) return;
    _filter = filter;
    _notify();
  }

  /// Loads the list, showing the loading state (first load, "Try again").
  Future<void> load() async {
    _state = AdminEventsState.loading;
    _notify();
    try {
      _all = await repository.allEvents();
      _state = AdminEventsState.loaded;
    } catch (_) {
      _state = AdminEventsState.error;
    }
    _notify();
  }

  /// Loads the list again without the loading state (pull to refresh, after
  /// a save). On failure the old list stays; returns false.
  Future<bool> refresh() async {
    if (_state != AdminEventsState.loaded) {
      await load();
      return _state == AdminEventsState.loaded;
    }
    try {
      _all = await repository.allEvents();
      _notify();
      return true;
    } catch (_) {
      return false;
    }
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
