import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../domain/celebrations.dart';
import '../../domain/run_detail.dart';
import '../../models/running_activity.dart';
import '../../repositories/activity_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/route_maps.dart';
import '../celebration/celebration_overlay.dart';
import 'pace_trend_chart.dart';

const _sheetPeek = 0.40;
const _sheetFull = 0.92;

/// Back button row over the top of the map (12 px padding + 44 px button).
const _topBarHeight = 12.0 + 44.0;

/// One saved run: a full-bleed route map behind a draggable sheet that
/// peeks at the headline numbers and, dragged up, covers the map with the
/// pace trend chart and the km splits. [activity] is shown immediately; the
/// document is then watched so "Waiting to sync" turns into "Synced".
///
/// Preview mode ([ActivityDetailScreen.review], or any activity without an
/// id): the run has not been saved yet, so there is no document to watch.
/// There is no back button and no sync chip, a "Review run" chip is shown
/// instead, and [reviewBar] sits under the sheet as the bottom bar.
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    super.key,
    required this.uid,
    required this.activity,
    this.repository,
    this.celebrations = const [],
  }) : reviewBar = null;

  /// The review page after a run: [activity] has no id yet and [reviewBar]
  /// holds the Save and Discard buttons.
  const ActivityDetailScreen.review({
    super.key,
    required this.uid,
    required this.activity,
    required Widget this.reviewBar,
  })  : repository = null,
        celebrations = const [];

  final String uid;
  final RunningActivity activity;
  final ActivityRepository? repository;
  final Widget? reviewBar;

  /// What the run just saved unlocked or broke (RunScreen passes it). Shown
  /// once over the screen right after it opens, never in preview mode, and
  /// never again on a rebuild.
  final List<Celebration> celebrations;

  /// An activity without an id is not a Firestore document (yet).
  bool get isPreview => activity.id.isEmpty;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  Stream<RunningActivity?>? _stream;
  final _sheet = DraggableScrollableController();

  /// Not shown yet; emptied before it is shown, so it is shown at most once.
  List<Celebration> _celebrations = const [];

  @override
  void initState() {
    super.initState();
    // A preview has no document: the repository is not even created.
    if (!widget.isPreview) {
      final repo = widget.repository ?? ActivityRepository();
      _stream = repo.watchActivity(widget.uid, widget.activity.id);
      _celebrations = widget.celebrations;
      if (_celebrations.isNotEmpty) {
        // After the first frame: the screen is already open and readable.
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _showCelebrations());
      }
    }
  }

  void _showCelebrations() {
    final items = _celebrations;
    _celebrations = const [];
    if (!mounted || items.isEmpty) return;
    try {
      showCelebrations(context, items);
    } catch (e) {
      // A celebration must never keep the saved run from being shown.
      debugPrint('Celebration not shown: $e');
    }
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stream = _stream;
    if (stream == null) return _scaffold(context, widget.activity);
    return StreamBuilder<RunningActivity?>(
      stream: stream,
      initialData: widget.activity,
      builder: (context, snap) =>
          _scaffold(context, snap.data ?? widget.activity),
    );
  }

  Widget _scaffold(BuildContext context, RunningActivity a) {
    final route = a.route.map((g) => LatLng(g.latitude, g.longitude)).toList();
    final splits = kmSplits(
      splitSeconds: a.splitSeconds,
      distanceKm: a.distanceKm,
      durationSeconds: a.durationSeconds,
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            // The sheet covers the bottom 40% and the buttons the top, so
            // the route is fitted into what is left (start and end point
            // used to disappear under the sheet).
            Positioned.fill(
              child: StaticRouteMap(
                route: route,
                topCovered: MediaQuery.paddingOf(context).top + _topBarHeight,
                bottomCovered: box.maxHeight * _sheetPeek,
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: widget.isPreview
                    ? const SizedBox(
                        height: 44,
                        child: Center(
                          child: _StatusChip(
                            label: 'Review run',
                            dotColor: AppColors.primary,
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          CircleIconButton(
                            icon: Icons.arrow_back,
                            tooltip: 'Back',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          _SyncChip(pending: a.isPending),
                        ],
                      ),
              ),
            ),
            _DetailSheet(activity: a, splits: splits, sheet: _sheet),
          ],
        ),
      ),
      // The bar is the Scaffold's own bottom bar, so the body (map and sheet)
      // is laid out above it and nothing is covered.
      bottomNavigationBar: widget.reviewBar,
    );
  }
}

/// Floats over the full-bleed map from the bottom, matching the Events
/// screen's draggable sheet mechanics: peeks at the headline numbers, drags
/// up to cover the map with the rest of the detail.
class _DetailSheet extends StatelessWidget {
  const _DetailSheet({
    required this.activity,
    required this.splits,
    required this.sheet,
  });

  final RunningActivity activity;
  final List<KmSplit> splits;
  final DraggableScrollableController sheet;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      controller: sheet,
      initialChildSize: _sheetPeek,
      minChildSize: _sheetPeek,
      maxChildSize: _sheetFull,
      snap: true,
      builder: (context, scrollController) {
        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: AppShadows.dock,
          ),
          child: _SheetContent(
            activity: activity,
            splits: splits,
            scrollController: scrollController,
          ),
        );
      },
    );
  }
}

/// Flat, card-free body: section headings, typography and dividers carry
/// the hierarchy instead of nested bordered boxes.
class _SheetContent extends StatelessWidget {
  const _SheetContent({
    required this.activity,
    required this.splits,
    required this.scrollController,
  });

  final RunningActivity activity;
  final List<KmSplit> splits;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    final bottomPad = 24 + MediaQuery.paddingOf(context).bottom;
    final fastest = splits.isEmpty
        ? null
        : splits.reduce((p, r) => r.paceSecPerKm < p.paceSecPerKm ? r : p);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPad),
      children: [
        Center(child: _dragHandle()),
        const SizedBox(height: 14),
        Text(formatHeaderDate(a.startedAt),
            style: AppText.bodySm),
        const SizedBox(height: 2),
        Text(activityTitle(a.startedAt), style: AppText.headlineLg),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(formatDistanceKm(a.distanceKm), style: AppText.telemetry),
            const SizedBox(width: 8),
            Text('km',
                style: AppText.number(24, color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 20),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Stat(
                  label: 'Duration',
                  value: formatDuration(a.durationSeconds),
                  unit: '',
                  caption: 'Moving time',
                ),
              ),
              Container(width: 1, color: AppColors.statDivider),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 18),
                  child: _Stat(
                    label: 'Avg pace',
                    value: formatPace(a.averagePaceSecPerKm),
                    unit: '/km',
                    caption: 'Per kilometre',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (fastest != null) ...[
          const SizedBox(height: 20),
          _Stat(
            label: 'Fastest split',
            value: formatSplitPace(fastest.paceSecPerKm.round()),
            unit: '/km',
            caption: fastest.partial
                ? 'Km ${fastest.index} (partial)'
                : 'Km ${fastest.index}',
          ),
        ],
        if (a.maxGapSeconds >= 30) ...[
          const SizedBox(height: 20),
          _GapWarning(seconds: a.maxGapSeconds),
        ],
        if (splits.length >= 2) ...[
          const SizedBox(height: 28),
          const Divider(height: 1, color: AppColors.hairline),
          const SizedBox(height: 20),
          Text('Pace analysis',
              style: AppText.headlineSm),
          const SizedBox(height: 14),
          PaceTrendChart(rows: splits),
        ],
        if (splits.isNotEmpty) ...[
          const SizedBox(height: 28),
          const Divider(height: 1, color: AppColors.hairline),
          const SizedBox(height: 20),
          _SplitsSection(rows: splits),
        ],
      ],
    );
  }

  Widget _dragHandle() => Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.outlineVariant,
          borderRadius: BorderRadius.circular(999),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.unit,
    required this.caption,
  });

  final String label;
  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.labelUnit),
        const SizedBox(height: 8),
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
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({required this.pending});
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return _StatusChip(
      label: pending ? 'Waiting to sync' : 'Synced',
      dotColor: pending ? AppColors.primary : AppColors.secondary,
    );
  }
}

/// Small white pill with a coloured dot over the map.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.dotColor});
  final String label;
  final Color dotColor;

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
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.labelCaption.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

/// Shown when GPS updates stopped for a long time during the run. Kept as a
/// flat coral banner (the one deliberate exception to "no cards" — a
/// warning needs to stand out from the surrounding flat content).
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

/// Pace for every kilometre. Longer bar = faster. The last row is a partial
/// kilometre when at least 100 m are left over.
class _SplitsSection extends StatelessWidget {
  const _SplitsSection({required this.rows});

  final List<KmSplit> rows;

  @override
  Widget build(BuildContext context) {
    final fastest =
        rows.map((r) => r.paceSecPerKm).reduce((a, b) => a < b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Splits',
            style: AppText.headlineSm),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(width: 48, child: Text('Km', style: AppText.labelUnit)),
            SizedBox(width: 56, child: Text('Pace', style: AppText.labelUnit)),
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
                  child: Text(
                    r.partial ? r.km.toStringAsFixed(2) : '${r.index}',
                    style:
                        AppText.bodyMd.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text(formatSplitPace(r.paceSecPerKm.round()),
                      style:
                          AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor:
                          (fastest / r.paceSecPerKm).clamp(0.3, 1.0).toDouble(),
                      child: Container(
                        height: 14,
                        decoration: BoxDecoration(
                          color: (rows.length > 1 && r.paceSecPerKm == fastest)
                              ? AppColors.primary
                              : AppColors.ink,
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
    );
  }
}
