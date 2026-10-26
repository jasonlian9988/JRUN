import 'geo_utils.dart';

class LatLngPoint {
  const LatLngPoint(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// One GPS reading, independent of any plugin so it can be unit-tested.
class FixPoint {
  const FixPoint({
    required this.lat,
    required this.lng,
    required this.accuracy,
  });
  final double lat;
  final double lng;
  final double accuracy;
}

enum SessionState { idle, running, paused, finished }

/// Turns a stream of GPS fixes into distance, moving time, km splits and a
/// route.
///
/// Distance uses the median of the last 5 fixes, counting a step only when
/// it is at least [minStepM]. Fixes arriving while paused are ignored, and
/// the smoothing restarts on resume so the gap is never added as distance.
class RunSession {
  RunSession({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static const double maxAccuracyM = 25.0;
  static const int smoothingWindow = 5;
  static const double minStepM = 5.0;
  static const double minRunMeters = 50.0;
  static const int minRunSeconds = 30;

  /// When a segment ends, the last raw fix is added if it is within this
  /// distance of the last smoothed point (rejects a lone bad fix).
  static const double maxTailFlushM = 40.0;

  SessionState _state = SessionState.idle;
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _segmentStart;
  int _accumulatedMs = 0;
  double _meters = 0;
  final List<FixPoint> _window = [];
  LatLngPoint? _lastSmooth;
  FixPoint? _lastRaw;
  final List<LatLngPoint> _route = [];

  // Km splits, in moving time.
  final List<int> _splitSeconds = [];
  double _lastSplitMs = 0;
  double _lastStepMs = 0;

  // Longest time without any fix while running.
  DateTime? _lastFixAt;
  int _maxGapMs = 0;

  SessionState get state => _state;
  DateTime? get startedAt => _startedAt;
  DateTime? get endedAt => _endedAt;
  List<LatLngPoint> get route => List.unmodifiable(_route);

  /// Seconds taken by each completed kilometre (moving time).
  List<int> get splitSeconds => List.unmodifiable(_splitSeconds);

  void start() {
    if (_state != SessionState.idle) return;
    _startedAt = _now();
    _segmentStart = _startedAt;
    _lastFixAt = _startedAt;
    _state = SessionState.running;
  }

  void pause() {
    if (_state != SessionState.running) return;
    _endSegment();
    _state = SessionState.paused;
  }

  void resume() {
    if (_state != SessionState.paused) return;
    _segmentStart = _now();
    _lastFixAt = _segmentStart;
    _window.clear();
    _lastSmooth = null;
    _lastRaw = null;
    _state = SessionState.running;
  }

  void finish() {
    if (_state != SessionState.running && _state != SessionState.paused) {
      return;
    }
    if (_state == SessionState.running) _endSegment();
    _endedAt = _now();
    _state = SessionState.finished;
  }

  /// Ends the current running segment: records any open GPS gap, stops the
  /// clock, then counts the last fixes that the median smoothing held back.
  void _endSegment() {
    _noteGap(_now());
    _closeSegment();
    _flushTail();
  }

  void _flushTail() {
    final last = _lastSmooth;
    final raw = _lastRaw;
    if (last == null || raw == null) return;
    final step = haversineMeters(last.lat, last.lng, raw.lat, raw.lng);
    if (step >= minStepM && step <= maxTailFlushM) {
      _addDistance(step);
      final end = LatLngPoint(raw.lat, raw.lng);
      _lastSmooth = end;
      _route.add(end);
    }
  }

  void _closeSegment() {
    final start = _segmentStart;
    if (start != null) {
      _accumulatedMs += _now().difference(start).inMilliseconds;
    }
    _segmentStart = null;
  }

  void _noteGap(DateTime now) {
    final last = _lastFixAt;
    if (last == null) return;
    final gap = now.difference(last).inMilliseconds;
    if (gap > _maxGapMs) _maxGapMs = gap;
  }

  int _movingMs() {
    final start = _segmentStart;
    final live = start == null ? 0 : _now().difference(start).inMilliseconds;
    return _accumulatedMs + live;
  }

  /// Adds distance and records a split each time a kilometre is crossed.
  /// The crossing time is interpolated inside the step that crossed it.
  void _addDistance(double step) {
    final nowMs = _movingMs().toDouble();
    final before = _meters;
    _meters += step;
    while (_meters >= (_splitSeconds.length + 1) * 1000.0) {
      final boundary = (_splitSeconds.length + 1) * 1000.0;
      final fraction = (boundary - before) / step;
      final crossMs = _lastStepMs + (nowMs - _lastStepMs) * fraction;
      _splitSeconds.add(((crossMs - _lastSplitMs) / 1000).round());
      _lastSplitMs = crossMs;
    }
    _lastStepMs = nowMs;
  }

  void addFix(FixPoint fix) {
    if (_state != SessionState.running) return;

    final now = _now();
    _noteGap(now);
    _lastFixAt = now;

    if (fix.accuracy > maxAccuracyM) return;
    _lastRaw = fix;

    _window.add(fix);
    if (_window.length > smoothingWindow) _window.removeAt(0);

    final lats = _window.map((f) => f.lat).toList()..sort();
    final lngs = _window.map((f) => f.lng).toList()..sort();
    final point = LatLngPoint(lats[lats.length ~/ 2], lngs[lngs.length ~/ 2]);

    final last = _lastSmooth;
    if (last == null) {
      _lastSmooth = point;
      _route.add(point);
      _lastStepMs = _movingMs().toDouble();
      return;
    }
    final step = haversineMeters(last.lat, last.lng, point.lat, point.lng);
    if (step >= minStepM) {
      _addDistance(step);
      _lastSmooth = point;
      _route.add(point);
    }
  }

  /// Moving time in whole seconds, excluding paused time.
  int get elapsedSeconds => _movingMs() ~/ 1000;

  double get distanceMeters => _meters;
  double get distanceKm => _meters / 1000;

  /// Seconds since the last fix while running (0 when not running).
  int get secondsSinceLastFix {
    final last = _lastFixAt;
    if (_state != SessionState.running || last == null) return 0;
    return _now().difference(last).inSeconds;
  }

  /// Longest time without a fix so far, including a gap that is still open.
  int get maxGapSeconds {
    final live = secondsSinceLastFix * 1000;
    return (_maxGapMs > live ? _maxGapMs : live) ~/ 1000;
  }

  /// Seconds per km, or null until enough distance has been covered.
  double? get avgPaceSecPerKm {
    if (_meters < minRunMeters) return null;
    return elapsedSeconds / distanceKm;
  }

  bool get isTooShort =>
      _meters < minRunMeters || elapsedSeconds < minRunSeconds;
}
