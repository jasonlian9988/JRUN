import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../services/location_tracking_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/auth_widgets.dart';

/// TEMPORARY experiment screen. It writes nothing to Firestore.
/// It shows live GPS data so we can measure: accuracy, update gaps, drift,
/// and whether tracking survives screen-off / app switching.
class GpsLabScreen extends StatefulWidget {
  const GpsLabScreen({super.key});

  @override
  State<GpsLabScreen> createState() => _GpsLabScreenState();
}

class _GpsLabScreenState extends State<GpsLabScreen>
    with WidgetsBindingObserver {
  final _service = LocationTrackingService();
  StreamSubscription<Position>? _sub;

  // Diagnostics
  bool? _serviceOn;
  String _permName = '?';
  bool _useForeground = true;
  String? _onceResult;
  bool _onceBusy = false;
  Timer? _noFixTimer;

  // Background (screen off / other app) measurements
  DateTime? _bgSince;
  int _bgTotalSec = 0;
  int _fixesInBackground = 0;
  int _gapsOver5 = 0;
  final List<String> _lifecycleLog = [];

  bool _tracking = false;
  String? _message;
  bool _offerSettings = false;

  // Live data
  int _fixCount = 0;
  Position? _last;
  DateTime? _firstFixTime;
  final List<Position> _recent = [];

  // Distance experiments
  double _rawMeters = 0; // every fix, no filtering
  double _filteredMeters = 0; // accuracy / jitter / speed filtered
  Position? _lastAccepted;
  double _smoothedMeters = 0; // median of last 5 fixes, then steps >= 5 m
  final List<Position> _window = [];
  (double, double)? _lastSmooth;
  int _skipped = 0;
  int _maxGapSec = 0;

  static const _maxAccuracyM = 20.0;
  static const _minStepM = 3.0;
  static const _maxSpeedMs = 12.0; // ~43 km/h, impossible for a runner

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  /// Records when the app goes to the background (screen locked or another
  /// app in front) so the screen-off duration is measured, not remembered.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_tracking) return;
    final now = DateTime.now();
    if (state == AppLifecycleState.paused && _bgSince == null) {
      _bgSince = now;
      _lifecycleLog.insert(0, '${_hms(now)}  app went to background');
    } else if (state == AppLifecycleState.resumed && _bgSince != null) {
      final secs = now.difference(_bgSince!).inSeconds;
      _bgTotalSec += secs;
      _bgSince = null;
      _lifecycleLog.insert(0, '${_hms(now)}  back in app (${secs}s away)');
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _noFixTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  DateTime _when(Position p) {
    final DateTime? t = p.timestamp;
    return t ?? DateTime.now();
  }

  void _resetStats() {
    _fixCount = 0;
    _last = null;
    _firstFixTime = null;
    _recent.clear();
    _rawMeters = 0;
    _filteredMeters = 0;
    _lastAccepted = null;
    _smoothedMeters = 0;
    _window.clear();
    _lastSmooth = null;
    _skipped = 0;
    _maxGapSec = 0;
    _bgSince = null;
    _bgTotalSec = 0;
    _fixesInBackground = 0;
    _gapsOver5 = 0;
    _lifecycleLog.clear();
  }

  Future<void> _refreshStatus() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    final perm = await Geolocator.checkPermission();
    if (!mounted) return;
    setState(() {
      _serviceOn = enabled;
      _permName = perm.name;
    });
  }

  Future<void> _getOnce() async {
    setState(() {
      _onceBusy = true;
      _onceResult = 'Waiting up to 25 s...';
    });
    final access = await _service.ensureAccess();
    if (!mounted) return;
    if (access != LocationAccessResult.granted) {
      setState(() {
        _onceBusy = false;
        _onceResult = 'No access: ${access.name}';
      });
      _refreshStatus();
      return;
    }
    try {
      final p = await _service.getOnce();
      if (mounted) {
        setState(() => _onceResult =
            'OK ${p.latitude.toStringAsFixed(5)}, '
            '${p.longitude.toStringAsFixed(5)}  '
            '+/-${p.accuracy.toStringAsFixed(0)} m');
      }
    } catch (e) {
      if (mounted) setState(() => _onceResult = 'Failed: $e');
    } finally {
      if (mounted) setState(() => _onceBusy = false);
    }
    _refreshStatus();
  }

  Future<void> _start() async {
    setState(() {
      _message = null;
      _offerSettings = false;
    });

    final access = await _service.ensureAccess();
    if (!mounted) return;
    _refreshStatus();
    if (access != LocationAccessResult.granted) {
      setState(() {
        _offerSettings = access == LocationAccessResult.deniedForever;
        _message = switch (access) {
          LocationAccessResult.serviceDisabled =>
            'Location is turned off. Turn on GPS in the phone settings.',
          LocationAccessResult.denied => 'Location permission was denied.',
          LocationAccessResult.deniedForever =>
            'Location permission is blocked. Open app settings and allow location.',
          LocationAccessResult.granted => null,
        };
      });
      return;
    }

    setState(() {
      _resetStats();
      _tracking = true;
    });

    _sub = _service.getLocationStream(foreground: _useForeground).listen(
      _onPosition,
      onError: (Object e) {
        if (mounted) setState(() => _message = 'Location error: $e');
      },
    );

    _noFixTimer?.cancel();
    _noFixTimer = Timer(const Duration(seconds: 30), () {
      if (mounted && _tracking && _fixCount == 0) {
        setState(() => _message = 'No fix after 30 s. Go outdoors with open '
            'sky and check that "Use precise location" is on for JRun.');
      }
    });
  }

  Future<void> _stop() async {
    _noFixTimer?.cancel();
    await _sub?.cancel();
    _sub = null;
    if (mounted) setState(() => _tracking = false);
  }

  void _onPosition(Position p) {
    if (!mounted) return;
    setState(() {
      if (_fixCount == 0) _message = null;
      if (_bgSince != null) _fixesInBackground++;
      final now = _when(p);
      _firstFixTime ??= now;

      final prev = _last;
      if (prev != null) {
        _rawMeters += Geolocator.distanceBetween(
            prev.latitude, prev.longitude, p.latitude, p.longitude);
        final gap = now.difference(_when(prev)).inSeconds;
        if (gap > _maxGapSec) _maxGapSec = gap;
        if (gap > 5) _gapsOver5++;
      }
      _last = p;
      _fixCount++;

      // Filtered distance
      if (p.accuracy > _maxAccuracyM) {
        _skipped++;
      } else {
        final acc = _lastAccepted;
        if (acc == null) {
          _lastAccepted = p;
        } else {
          final d = Geolocator.distanceBetween(
              acc.latitude, acc.longitude, p.latitude, p.longitude);
          final dt = now.difference(_when(acc)).inMilliseconds / 1000.0;
          final speed = dt > 0 ? d / dt : 0.0;
          if (d >= _minStepM && speed <= _maxSpeedMs) {
            _filteredMeters += d;
            _lastAccepted = p;
          } else {
            _skipped++;
          }
        }
      }

      // Smoothed distance: median of the last 5 fixes, then accept steps >= 5 m
      _window.add(p);
      if (_window.length > 5) _window.removeAt(0);
      final lats = _window.map((f) => f.latitude).toList()..sort();
      final lngs = _window.map((f) => f.longitude).toList()..sort();
      final medLat = lats[lats.length ~/ 2];
      final medLng = lngs[lngs.length ~/ 2];
      final sm = _lastSmooth;
      if (sm == null) {
        _lastSmooth = (medLat, medLng);
      } else {
        final d =
            Geolocator.distanceBetween(sm.$1, sm.$2, medLat, medLng);
        if (d >= 5) {
          _smoothedMeters += d;
          _lastSmooth = (medLat, medLng);
        }
      }

      _recent.insert(0, p);
      if (_recent.length > 8) _recent.removeLast();
    });
  }

  String _hms(DateTime t) {
    final l = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
  }

  String _span() {
    final first = _firstFixTime;
    final last = _last;
    if (first == null || last == null) return '-';
    final s = _when(last).difference(first).inSeconds;
    return '${s ~/ 60}m ${s % 60}s';
  }

  @override
  Widget build(BuildContext context) {
    final p = _last;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () async {
                      await _stop();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                  const SizedBox(width: 12),
                  Text('GPS lab', style: AppText.headlineMd),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                children: [
                  _Card(
                    title: 'STATUS',
                    rows: [
                      ('Tracking', _tracking ? 'ON' : 'off'),
                      ('Fixes received', '$_fixCount'),
                      ('Span first to last fix', _span()),
                      ('Longest gap between fixes', '$_maxGapSec s'),
                      ('Gaps longer than 5 s', '$_gapsOver5'),
                      (
                        'Time in background / screen off',
                        '${_bgTotalSec ~/ 60}m ${_bgTotalSec % 60}s'
                      ),
                      ('Fixes received in background', '$_fixesInBackground'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _Card(
                    title: 'DIAGNOSTICS',
                    rows: [
                      (
                        'Location service',
                        _serviceOn == null ? '?' : (_serviceOn! ? 'ON' : 'OFF')
                      ),
                      ('App permission', _permName),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Foreground service + notification',
                            style: AppText.bodyMuted),
                      ),
                      Switch(
                        value: _useForeground,
                        onChanged: _tracking
                            ? null
                            : (v) => setState(() => _useForeground = v),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: (_onceBusy || _tracking) ? null : _getOnce,
                      child: Text('Get position once (25 s)',
                          style: AppText.link),
                    ),
                  ),
                  if (_onceResult != null)
                    Text(_onceResult!, style: AppText.bodyMd),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    AuthErrorText(_message),
                    if (_offerSettings)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: Geolocator.openAppSettings,
                          child: Text('Open app settings', style: AppText.link),
                        ),
                      ),
                  ],
                  if (_tracking)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        'No tracking notification in the status bar? Enable '
                        'notifications for JRun in Settings > Apps > JRun > '
                        'Notifications, and note whether you had them on or '
                        'off in your results.',
                        style: AppText.bodyMuted,
                      ),
                    ),
                  const SizedBox(height: 16),
                  _Card(
                    title: 'LATEST FIX',
                    rows: [
                      ('Latitude', p == null ? '-' : p.latitude.toStringAsFixed(6)),
                      ('Longitude', p == null ? '-' : p.longitude.toStringAsFixed(6)),
                      ('Accuracy', p == null ? '-' : '+/- ${p.accuracy.toStringAsFixed(1)} m'),
                      ('Speed', p == null ? '-' : '${(p.speed * 3.6).toStringAsFixed(1)} km/h'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Card(
                    title: 'DISTANCE EXPERIMENT',
                    rows: [
                      ('Raw (all fixes)', '${_rawMeters.toStringAsFixed(1)} m'),
                      ('Filtered (threshold)', '${_filteredMeters.toStringAsFixed(1)} m'),
                      ('Smoothed (median of 5)', '${_smoothedMeters.toStringAsFixed(1)} m'),
                      ('Fixes skipped by filter', '$_skipped'),
                    ],
                    footer: 'Threshold: accuracy <= ${_maxAccuracyM.toInt()} m, '
                        'step >= ${_minStepM.toInt()} m, speed <= '
                        '${_maxSpeedMs.toInt()} m/s. Smoothed: median of the '
                        'last 5 fixes, steps >= 5 m. Compare both with the '
                        'real distance you walked.',
                  ),
                  const SizedBox(height: 16),
                  Text('BACKGROUND LOG', style: AppText.labelUnit),
                  const SizedBox(height: 8),
                  if (_lifecycleLog.isEmpty)
                    Text('None yet.', style: AppText.bodyMuted)
                  else
                    for (final l in _lifecycleLog.take(6))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(l,
                            style: AppText.bodySm
                                .copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                  const SizedBox(height: 16),
                  Text('RECENT FIXES', style: AppText.labelUnit),
                  const SizedBox(height: 8),
                  if (_recent.isEmpty)
                    Text('No fixes yet.', style: AppText.bodyMuted)
                  else
                    for (final f in _recent)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${_hms(_when(f))}  ${f.latitude.toStringAsFixed(5)}, '
                          '${f.longitude.toStringAsFixed(5)}  '
                          '+/-${f.accuracy.toStringAsFixed(0)}m',
                          style: AppText.bodySm
                              .copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PillButton(
                    label: _tracking ? 'Stop tracking' : 'Start tracking',
                    onPressed: _tracking ? _stop : _start,
                  ),
                  if (!_tracking && _fixCount > 0)
                    TextButton(
                      onPressed: () => setState(_resetStats),
                      child: Text('Clear results', style: AppText.link),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.rows, this.footer});

  final String title;
  final List<(String, String)> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.amberBorder),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.labelUnit),
          const SizedBox(height: 8),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(r.$1, style: AppText.bodyMuted)),
                  Text(r.$2,
                      style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          if (footer != null) ...[
            const SizedBox(height: 6),
            Text(footer!, style: AppText.bodySm),
          ],
        ],
      ),
    );
  }
}
