import 'package:flutter/material.dart';
import '../../models/running_activity.dart';
import '../../repositories/activity_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/route_thumbnail.dart';
import 'activity_detail_screen.dart';

/// List of the user's saved runs, newest first.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.uid, this.repository});

  final String uid;
  final ActivityRepository? repository;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final ActivityRepository _repo;
  late final Stream<List<RunningActivity>> _stream;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? ActivityRepository();
    _stream = _repo.watchActivities(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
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
                  const SizedBox(width: 12),
                  Text('Run history', style: AppText.headlineMd),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<RunningActivity>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          "Couldn't load your runs. Check your connection.",
                          textAlign: TextAlign.center,
                          style: AppText.bodyMuted,
                        ),
                      ),
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    );
                  }
                  final runs = snap.data!;
                  if (runs.isEmpty) return const _EmptyState();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: runs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) => _ActivityCard(
                      activity: runs[i],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ActivityDetailScreen(
                            uid: widget.uid,
                            activity: runs[i],
                            repository: _repo,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.directions_run,
                  size: 40, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 20),
            Text('No runs recorded yet', style: AppText.headlineMd),
            const SizedBox(height: 6),
            Text(
              'Track your first run and it will show up here.',
              textAlign: TextAlign.center,
              style: AppText.bodyMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity, required this.onTap});

  final RunningActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = activity;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.amberBorder),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                RouteThumbnail(route: a.route, size: 72),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(activityTitle(a.startedAt),
                                overflow: TextOverflow.ellipsis,
                                style: AppText.headlineSm),
                          ),
                          if (a.isPending) ...[
                            const SizedBox(width: 8),
                            const _PendingChip(),
                          ],
                        ],
                      ),
                      Text(formatHeaderDate(a.startedAt), style: AppText.bodySm),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            formatDistanceKm(a.distanceKm),
                            style: AppText.telemetrySm.copyWith(fontSize: 22),
                          ),
                          const SizedBox(width: 4),
                          Text('KM', style: AppText.labelUnit),
                        ],
                      ),
                      Text(
                        '${formatDuration(a.durationSeconds)}  \u2022  '
                        '${formatPace(a.averagePaceSecPerKm)} /km',
                        style: AppText.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right,
                    size: 20, color: AppColors.outlineVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PendingChip extends StatelessWidget {
  const _PendingChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Waiting to sync',
        style: AppText.labelCaption.copyWith(color: AppColors.primaryDark),
      ),
    );
  }
}
