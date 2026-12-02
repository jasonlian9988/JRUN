import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../domain/celebrations.dart';
import '../../models/running_activity.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../viewmodels/achievements_viewmodel.dart';
import '../../viewmodels/profile_store.dart';
import '../../viewmodels/run_viewmodel.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/route_maps.dart';
import '../history/activity_detail_screen.dart';
import 'run_review_bar.dart';

/// Live run screen. Needs a RunViewModel and a ProfileStore above it.
class RunScreen extends StatefulWidget {
  const RunScreen({super.key});

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  int _recenterToken = 0;
  int _tileErrors = 0; // debug only
  String? _lastTileError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RunViewModel>().init();
    });
  }

  void _holdHint() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press and hold Finish to end your run.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  Future<void> _afterSave(
    RunningActivity? saved, [
    List<Celebration> celebrations = const [],
  ]) async {
    if (!mounted || saved == null) return;
    final vm = context.read<RunViewModel>();
    context.read<ProfileStore>().addRun(saved.distanceKm);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ActivityDetailScreen(
          uid: vm.uid,
          activity: saved,
          celebrations: celebrations,
        ),
      ),
    );
  }

  /// The achievements above this screen, or null without one (then the run
  /// is saved exactly as before and nothing is celebrated).
  AchievementsViewModel? _achievements() {
    try {
      return context.read<AchievementsViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _finish() async {
    final vm = context.read<RunViewModel>();
    HapticFeedback.mediumImpact();
    if (vm.isTooShort) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Run too short', style: AppText.headlineSm),
          content: Text(
            'Runs under 50 m or 30 s are not saved. Discard this run?',
            style: AppText.bodyMuted,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Keep running', style: AppText.link),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('Discard',
                  style: AppText.link.copyWith(color: AppColors.error)),
            ),
          ],
        ),
      );
      if (discard == true && mounted) {
        vm.discard();
        Navigator.of(context).pop();
      }
      return;
    }
    // Nothing is written yet: the review page offers Save run and Discard.
    await vm.finish();
  }

  /// "Save run" (and "Retry save") on the review page.
  Future<void> _saveReviewed() async {
    final vm = context.read<RunViewModel>();
    final achievements = _achievements();
    if (achievements == null) {
      await _afterSave(await vm.confirmSave());
      return;
    }
    // Reads the achievements before the save, calls confirmSave once and
    // compares after it succeeded. A failed save celebrates nothing.
    final result = await achievements.saveWithCelebrations(vm.confirmSave);
    await _afterSave(result.activity, result.celebrations);
  }

  /// Asks before a reviewed run is thrown away.
  Future<void> _confirmDiscard() async {
    final vm = context.read<RunViewModel>();
    if (vm.phase == RunPhase.saving) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Discard this run?', style: AppText.headlineSm),
        content: Text(
          "This run will not be saved and can't be recovered.",
          style: AppText.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep reviewing', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Discard',
                style: AppText.link.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      vm.discard();
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmLeave() async {
    final vm = context.read<RunViewModel>();
    if (vm.phase == RunPhase.saving) return;
    // Back on the review page asks the same question as the Discard button.
    if (vm.phase == RunPhase.review || vm.phase == RunPhase.saveFailed) {
      await _confirmDiscard();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Leave this run?', style: AppText.headlineSm),
        content: Text(
          'Going back now discards the run. Hold Finish to review and save it instead.',
          style: AppText.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep running', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Discard run',
                style: AppText.link.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      vm.discard();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RunViewModel>();
    final reviewing = vm.phase == RunPhase.review ||
        vm.phase == RunPhase.saving ||
        vm.phase == RunPhase.saveFailed;
    final active = vm.phase == RunPhase.running ||
        vm.phase == RunPhase.paused ||
        reviewing;
    final reviewed = vm.pendingActivity;

    return PopScope(
      canPop: !active,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      // After "hold Finish" the whole result is shown on the review page,
      // until the run is saved or discarded.
      child: reviewing && reviewed != null
          ? ActivityDetailScreen.review(
              uid: vm.uid,
              activity: reviewed,
              reviewBar: RunReviewBar(
                activity: reviewed,
                saving: vm.phase == RunPhase.saving,
                error: vm.phase == RunPhase.saveFailed ? vm.saveError : null,
                onSave: _saveReviewed,
                onDiscard: _confirmDiscard,
              ),
            )
          : _liveScreen(vm, active),
    );
  }

  /// The run screen proper: the map above, numbers and controls below.
  Widget _liveScreen(RunViewModel vm, bool active) {
    final fix = vm.currentFix;
    final current = fix == null ? null : LatLng(fix.latitude, fix.longitude);
    final route = vm.route.map((p) => LatLng(p.lat, p.lng)).toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Column(
        children: [
          Expanded(
            flex: 52,
            child: Stack(
              children: [
                Positioned.fill(
                  child: LiveRouteMap(
                    route: route,
                    current: current,
                    recenterToken: _recenterToken,
                    onTileError: (e) {
                      if (!mounted) return;
                      setState(() {
                        _tileErrors++;
                        _lastTileError = e.toString();
                      });
                    },
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          active
                              ? const SizedBox(width: 44, height: 44)
                              : CircleIconButton(
                                  icon: Icons.arrow_back,
                                  tooltip: 'Back',
                                  onPressed: () =>
                                      Navigator.of(context).pop(),
                                ),
                          Expanded(child: Center(child: _statusChip(vm))),
                          _GpsPill(quality: vm.gpsQuality),
                        ],
                      ),
                    ),
                  ),
                ),
                if (kDebugMode && _tileErrors > 0)
                  Positioned(
                    left: 8,
                    right: 72,
                    bottom: 36,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xE6FFE0DC),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'map tiles failed: $_tileErrors  '
                        '${(_lastTileError ?? '').split('\n').first}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.error),
                      ),
                    ),
                  ),
                Positioned(
                  right: 16,
                  bottom: 24,
                  child: _MapButton(
                    icon: Icons.my_location,
                    tooltip: 'Recenter',
                    onTap: () => setState(() => _recenterToken++),
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 48, child: _panel(vm)),
        ],
      ),
    );
  }

  Widget _statusChip(RunViewModel vm) {
    final (String label, Color color) = switch (vm.phase) {
      RunPhase.preparing => ('Starting', AppColors.muted),
      RunPhase.noAccess => ('No location', AppColors.coral),
      RunPhase.ready => ('Ready', AppColors.secondary),
      RunPhase.running => ('Running', AppColors.secondary),
      RunPhase.paused => ('Paused', AppColors.primary),
      // Not reached: the review page replaces this screen in these phases.
      RunPhase.review ||
      RunPhase.saving ||
      RunPhase.saveFailed =>
        ('Finished', AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.amberBorder),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label, style: AppText.headlineSm),
        ],
      ),
    );
  }

  Widget _panel(RunViewModel vm) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Color(0x142B2420),
            offset: Offset(0, -12),
            blurRadius: 32,
            spreadRadius: -4,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hairline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),
              Text('Distance', style: AppText.labelUnit),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatDistanceKm(vm.distanceKm),
                    style: AppText.number(72),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'km',
                    style: AppText.number(28, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _Tile(
                      label: 'Time',
                      value: formatDuration(vm.elapsedSeconds),
                      caption: 'Moving',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Tile(
                      label: 'Avg pace',
                      value: formatPace(vm.avgPaceSecPerKm),
                      caption: '/km',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _controls(vm),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls(RunViewModel vm) {
    switch (vm.phase) {
      case RunPhase.preparing:
      case RunPhase.ready:
        return _startBlock(vm);
      case RunPhase.noAccess:
        return Column(
          children: [
            AuthErrorText(vm.accessMessage),
            if (vm.offerSettings)
              TextButton(
                onPressed: Geolocator.openAppSettings,
                child: Text('Open app settings', style: AppText.link),
              ),
            const SizedBox(height: 8),
            PillButton(label: 'Try again', onPressed: vm.init),
          ],
        );
      case RunPhase.running:
      case RunPhase.paused:
        return _activeControls(vm);
      case RunPhase.review:
      case RunPhase.saving:
      case RunPhase.saveFailed:
        // The review page (saving, error, retry, discard) replaces this
        // screen in these phases.
        return const SizedBox.shrink();
    }
  }

  Widget _startBlock(RunViewModel vm) {
    final text = vm.phase == RunPhase.preparing
        ? 'Checking location...'
        : switch (vm.gpsQuality) {
            GpsQuality.good => 'GPS ready',
            GpsQuality.ok => 'GPS ready (accuracy fair)',
            GpsQuality.poor => 'GPS signal weak. Move to open sky.',
            GpsQuality.none => 'Searching for GPS...',
          };
    return Column(
      children: [
        PillButton(
          label: 'Start',
          trailingIcon: Icons.play_arrow_rounded,
          loading: !vm.canStart,
          onPressed: vm.canStart ? vm.start : null,
        ),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center, style: AppText.bodyMuted),
        const _BatteryTip(),
        if (vm.streamError != null) AuthErrorText(vm.streamError),
      ],
    );
  }

  Widget _activeControls(RunViewModel vm) {
    final paused = vm.phase == RunPhase.paused;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CircleAction(
              label: paused ? 'Resume' : 'Pause',
              icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              color: AppColors.primary,
              filled: paused,
              onTap: paused ? vm.resume : vm.pause,
            ),
            const SizedBox(width: 32),
            _CircleAction(
              label: 'Finish',
              caption: 'Hold',
              icon: Icons.stop_rounded,
              color: AppColors.coral,
              filled: true,
              onTap: _holdHint,
              onLongPress: _finish,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _HintPill(paused: paused),
        if (!paused && vm.staleSeconds >= 20)
          _StaleWarning(seconds: vm.staleSeconds),
        if (vm.streamError != null) AuthErrorText(vm.streamError),
      ],
    );
  }
}

class _GpsPill extends StatelessWidget {
  const _GpsPill({required this.quality});
  final GpsQuality quality;

  @override
  Widget build(BuildContext context) {
    final color = switch (quality) {
      GpsQuality.good => AppColors.secondary,
      GpsQuality.ok => AppColors.primary,
      GpsQuality.poor || GpsQuality.none => AppColors.coral,
    };
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('GPS',
              style:
                  AppText.labelCaption.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        shape: BoxShape.circle,
        boxShadow: AppShadows.card,
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 22, color: AppColors.primary),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.caption});

  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.amberBorder),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Text(label, style: AppText.labelUnit),
          const SizedBox(height: 4),
          Text(value, style: AppText.telemetrySm),
          const SizedBox(height: 2),
          Text(caption, style: AppText.labelCaption),
        ],
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.onTap,
    this.onLongPress,
    this.caption,
  });

  final String label;
  final String? caption;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : AppColors.surface,
              border: filled ? null : Border.all(color: color, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x262B2420),
                  offset: Offset(0, 8),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Icon(icon, size: 34, color: filled ? Colors.white : color),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
        if (caption != null) Text(caption!, style: AppText.labelCaption),
      ],
    );
  }
}

class _HintPill extends StatelessWidget {
  const _HintPill({required this.paused});
  final bool paused;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_outline, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Hold Finish to end your run', style: AppText.bodySm),
          ),
          Text(
            paused ? 'Paused' : 'Running',
            style: AppText.labelCaption.copyWith(
              color: paused ? AppColors.muted : AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BatteryTip extends StatelessWidget {
  const _BatteryTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "For reliable tracking with the screen off, set JRun's battery "
              'usage to Unrestricted.',
              style: AppText.bodySm.copyWith(color: AppColors.ink),
            ),
          ),
          TextButton(
            onPressed: Geolocator.openAppSettings,
            child: Text('Settings', style: AppText.link),
          ),
        ],
      ),
    );
  }
}

class _StaleWarning extends StatelessWidget {
  const _StaleWarning({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        'No GPS update for ${seconds}s. Distance may be missing. '
        'Check battery settings.',
        textAlign: TextAlign.center,
        style: AppText.bodySm.copyWith(color: AppColors.coral),
      ),
    );
  }
}
