import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../models/running_activity.dart';
import '../../repositories/activity_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/route_maps.dart';

/// One saved run: route map, distance, time, pace and km splits.
/// [activity] is shown immediately; the document is then watched so the
/// "Waiting to sync" label turns into "Synced" when the server confirms.
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    super.key,
    required this.uid,
    required this.activity,
    this.repository,
  });

  final String uid;
  final RunningActivity activity;
  final ActivityRepository? repository;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  late final Stream<RunningActivity?> _stream;

  @override
  void initState() {
    super.initState();
    final repo = widget.repository ?? ActivityRepository();
    _stream = repo.watchActivity(widget.uid, widget.activity.id);
  }

  BoxDecoration _card() => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.amberBorder),
        boxShadow: AppShadows.card,
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RunningActivity?>(
      stream: _stream,
      initialData: widget.activity,
      builder: (context, snap) {
        final a = snap.data ?? widget.activity;
        final route =
            a.route.map((g) => LatLng(g.latitude, g.longitude)).toList();

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    children: [
                      CircleIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              formatHeaderDate(a.startedAt).toUpperCase(),
                              style: AppText.labelCaption,
                            ),
                            Text(activityTitle(a.startedAt),
                                style: AppText.headlineSm
                                    .copyWith(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 44, height: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Container(
                        height: 288,
                        decoration: _card(),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned.fill(child: StaticRouteMap(route: route)),
                            Positioned(
                              top: 12,
                              left: 12,
                              child: _SyncChip(pending: a.isPending),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: _card(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TOTAL DISTANCE', style: AppText.labelUnit),
                            const SizedBox(height: 2),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(formatDistanceKm(a.distanceKm),
                                    style: AppText.telemetry),
                                const SizedBox(width: 6),
                                Text('km',
                                    style: AppText.headlineSm
                                        .copyWith(color: AppColors.muted)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricCard(
                              decoration: _card(),
                              icon: Icons.schedule,
                              label: 'DURATION',
                              value: formatDuration(a.durationSeconds),
                              unit: '',
                              caption: 'Moving time',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricCard(
                              decoration: _card(),
                              icon: Icons.speed,
                              label: 'AVG PACE',
                              value: formatPace(a.averagePaceSecPerKm),
                              unit: '/km',
                              caption: 'Per kilometre',
                            ),
                          ),
                        ],
                      ),
                      if (a.maxGapSeconds >= 30) ...[
                        const SizedBox(height: 12),
                        _GapWarning(seconds: a.maxGapSeconds),
                      ],
                      const SizedBox(height: 12),
                      _SplitsCard(activity: a, decoration: _card()),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.pending});
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xE6FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: pending ? AppColors.primary : AppColors.secondary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            pending ? 'Waiting to sync' : 'Synced',
            style: AppText.labelCaption.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.decoration,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
  });

  final BoxDecoration decoration;
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppText.labelUnit),
              Icon(icon, size: 18, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.telemetrySm),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(unit, style: AppText.bodySm),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(caption, style: AppText.labelCaption),
        ],
      ),
    );
  }
}

/// Shown when GPS updates stopped for a long time during the run.
class _GapWarning extends StatelessWidget {
  const _GapWarning({required this.seconds});
  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE4DE),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x4DE06D53)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              size: 20, color: AppColors.coral),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'GPS updates stopped for up to ${formatDuration(seconds)} '
              'during this run, so the distance may be too low. Setting '
              "JRun's battery usage to Unrestricted can help.",
              style: AppText.bodySm.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitRow {
  const _SplitRow(this.label, this.paceSec, {this.partial = false});
  final String label;
  final double paceSec;
  final bool partial;
}

/// Pace for every kilometre. Longer bar = faster. The last row is a partial
/// kilometre when at least 100 m are left over.
class _SplitsCard extends StatelessWidget {
  const _SplitsCard({required this.activity, required this.decoration});

  final RunningActivity activity;
  final BoxDecoration decoration;

  List<_SplitRow> _rows() {
    final a = activity;
    final rows = <_SplitRow>[];
    for (var i = 0; i < a.splitSeconds.length; i++) {
      if (a.splitSeconds[i] > 0) {
        rows.add(_SplitRow('${i + 1}', a.splitSeconds[i].toDouble()));
      }
    }
    final partialKm = a.distanceKm - a.splitSeconds.length;
    final usedSec = a.splitSeconds.fold<int>(0, (sum, e) => sum + e);
    final restSec = a.durationSeconds - usedSec;
    if (partialKm >= 0.10 && restSec > 0) {
      rows.add(_SplitRow(
        partialKm.toStringAsFixed(2),
        restSec / partialKm,
        partial: true,
      ));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    if (rows.isEmpty) return const SizedBox.shrink();

    final fastest = rows.map((r) => r.paceSec).reduce((a, b) => a < b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Splits',
              style: AppText.headlineSm.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(width: 48, child: Text('KM', style: AppText.labelUnit)),
              SizedBox(width: 56, child: Text('PACE', style: AppText.labelUnit)),
            ],
          ),
          const Divider(height: 16, thickness: 1, color: AppColors.dividerSoft),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(r.label,
                        style:
                            AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  SizedBox(
                    width: 56,
                    child: Text(formatSplitPace(r.paceSec.round()),
                        style:
                            AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor:
                            (fastest / r.paceSec).clamp(0.3, 1.0).toDouble(),
                        child: Container(
                          height: 14,
                          decoration: BoxDecoration(
                            color: (rows.length > 1 && r.paceSec == fastest)
                                ? AppColors.primaryDark
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(7),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (rows.any((r) => r.partial)) ...[
            const SizedBox(height: 6),
            Text('The last row is a partial kilometre.',
                style: AppText.labelCaption),
          ],
        ],
      ),
    );
  }
}
