import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../domain/geo_utils.dart';
import '../domain/run_session.dart';
import '../models/running_activity.dart';
import '../repositories/activity_repository.dart';
import '../services/location_tracking_service.dart';

/// `review`: the run is finished and shown on the review page; nothing has
/// been written yet. The user then saves it (`saving`, or `saveFailed` and a
/// retry) or discards it.
enum RunPhase {
  preparing,
  noAccess,
  ready,
  running,
  paused,
  review,
  saving,
  saveFailed,
}

enum GpsQuality { none, poor, ok, good }

/// Drives the Run screen: GPS preview before the run, then a [RunSession]
/// fed by the foreground-service location stream, then saving.
class RunViewModel extends ChangeNotifier {
  RunViewModel({
    required this.uid,
    required this.displayName,
    required LocationTrackingService location,
    required ActivityRepository activities,
    RunSession? session,
  })  : _location = location,
        _activities = activities,
        _session = session ?? RunSession();

  final String uid;
  final String displayName;
  final LocationTrackingService _location;
  final ActivityRepository _activities;
  final RunSession _session;

  RunPhase _phase = RunPhase.preparing;
  String? _accessMessage;
  bool _offerSettings = false;
  String? _streamError;
  String? _saveError;
  Position? _lastFix;
  DateTime? _lastFixAt;
  StreamSubscription<Position>? _sub;
  Timer? _ticker;
  RunningActivity? _pending;
  bool _disposed = false;

  RunPhase get phase => _phase;
  String? get accessMessage => _accessMessage;
  bool get offerSettings => _offerSettings;
  String? get streamError => _streamError;
  String? get saveError => _saveError;
  Position? get currentFix => _lastFix;

  /// The finished run (id '') while it is being reviewed, saved or retried.
  /// Null before the run ends and after [discard].
  RunningActivity? get pendingActivity => _pending;

  int get elapsedSeconds => _session.elapsedSeconds;
  double get distanceKm => _session.distanceKm;
  double? get avgPaceSecPerKm => _session.avgPaceSecPerKm;
  List<LatLngPoint> get route => _session.route;
  bool get isTooShort => _session.isTooShort;

  /// Seconds since the last GPS fix while running (0 otherwise).
  int get staleSeconds => _session.secondsSinceLastFix;

  GpsQuality get gpsQuality {
    final fix = _lastFix;
    final at = _lastFixAt;
    if (fix == null || at == null) return GpsQuality.none;
    if (DateTime.now().difference(at).inSeconds > 10) return GpsQuality.none;
    if (fix.accuracy <= 10) return GpsQuality.good;
    if (fix.accuracy <= 25) return GpsQuality.ok;
    return GpsQuality.poor;
  }

  bool get canStart =>
      _phase == RunPhase.ready &&
      (gpsQuality == GpsQuality.good || gpsQuality == GpsQuality.ok);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _setPhase(RunPhase p) {
    _phase = p;
    _notify();
  }

  /// Checks permissions and starts a GPS preview (no foreground service yet).
  Future<void> init() async {
    _setPhase(RunPhase.preparing);
    final access = await _location.ensureAccess();
    if (_disposed) return;
    if (access != LocationAccessResult.granted) {
      _offerSettings = access == LocationAccessResult.deniedForever;
      _accessMessage = switch (access) {
        LocationAccessResult.serviceDisabled =>
          'Location is turned off. Turn on GPS in the phone settings.',
        LocationAccessResult.denied =>
          'JRun needs location permission to record your run.',
        LocationAccessResult.deniedForever =>
          'Location permission is blocked. Open app settings and allow location.',
        LocationAccessResult.granted => null,
      };
      _setPhase(RunPhase.noAccess);
      return;
    }
    _accessMessage = null;
    _offerSettings = false;
    _openStream(foreground: false);
    _setPhase(RunPhase.ready);
  }

  void _openStream({required bool foreground}) {
    _sub?.cancel();
    _streamError = null;
    _sub = _location.getLocationStream(foreground: foreground).listen(
      _onPosition,
      onError: (Object e) {
        _streamError = 'Location error: $e';
        _notify();
      },
    );
  }

  void _onPosition(Position p) {
    _lastFix = p;
    _lastFixAt = DateTime.now();
    if (_phase == RunPhase.running) {
      _session.addFix(
        FixPoint(lat: p.latitude, lng: p.longitude, accuracy: p.accuracy),
      );
    }
    _notify();
  }

  /// Starts the run and switches to the foreground-service stream so
  /// tracking can continue with the screen off.
  Future<void> start() async {
    if (!canStart) return;
    await _sub?.cancel();
    _sub = null;
    _session.start();
    _openStream(foreground: true);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _notify());
    _setPhase(RunPhase.running);
  }

  void pause() {
    if (_phase != RunPhase.running) return;
    _session.pause();
    _setPhase(RunPhase.paused);
  }

  void resume() {
    if (_phase != RunPhase.paused) return;
    _session.resume();
    _setPhase(RunPhase.running);
  }

  /// Ends the run and moves to [RunPhase.review]. Tracking stops at once, so
  /// the distance cannot change while the user looks at the result, and
  /// nothing is written to Firestore: the user chooses [confirmSave] or
  /// [discard].
  ///
  /// The phase changes before the location subscription has finished
  /// cancelling, so a fix that arrives in between is ignored (fixes only reach
  /// the session while running).
  Future<void> finish() async {
    if (_phase != RunPhase.running && _phase != RunPhase.paused) return;
    _session.finish();
    _ticker?.cancel();
    _ticker = null;
    final sub = _sub;
    _sub = null;

    final started = _session.startedAt ?? DateTime.now();
    _pending = RunningActivity(
      id: '',
      startedAt: started,
      endedAt: _session.endedAt ?? DateTime.now(),
      durationSeconds: _session.elapsedSeconds,
      distanceKm: _session.distanceKm,
      route: _session.route.map((p) => GeoPoint(p.lat, p.lng)).toList(),
      weekId: weekIdFor(started),
      splitSeconds: _session.splitSeconds,
      maxGapSeconds: _session.maxGapSeconds,
    );
    _saveError = null;
    _setPhase(RunPhase.review);
    await sub?.cancel();
  }

  /// Writes the reviewed run. Returns the saved activity, or null when saving
  /// failed (see [saveError]; the run is kept and [retrySave] can try again)
  /// or when called in the wrong phase. Only acts in [RunPhase.review] and
  /// [RunPhase.saveFailed]: a second call while saving writes nothing.
  Future<RunningActivity?> confirmSave() async {
    if (_phase != RunPhase.review && _phase != RunPhase.saveFailed) return null;
    return _save();
  }

  /// Same guard as [confirmSave].
  Future<RunningActivity?> retrySave() => confirmSave();

  Future<RunningActivity?> _save() async {
    final pending = _pending;
    if (pending == null) return null;
    _saveError = null;
    // Set before the first await, so a second tap in the same moment is
    // already refused by the phase guard.
    _setPhase(RunPhase.saving);
    try {
      // The phase stays `saving` after a success: the screen then moves on to
      // the saved run, and nothing can save it a second time.
      return await _activities.saveActivity(
        uid: uid,
        displayName: displayName,
        activity: pending,
      );
    } on FirebaseException catch (e) {
      _saveError = e.code == 'permission-denied'
          ? 'Not allowed to save. Log out and log in again.'
          : 'Could not save your run. Check your connection and try again.';
      _setPhase(RunPhase.saveFailed);
      return null;
    } catch (_) {
      _saveError = 'Something went wrong while saving.';
      _setPhase(RunPhase.saveFailed);
      return null;
    }
  }

  /// Drops the run without saving (too short, or the user chose to). Writes
  /// nothing. Ignored while a save is in flight: that write would still happen.
  void discard() {
    if (_phase == RunPhase.saving) return;
    _ticker?.cancel();
    _ticker = null;
    _sub?.cancel();
    _sub = null;
    _pending = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
