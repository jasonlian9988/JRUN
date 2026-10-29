import 'package:flutter/material.dart';
import '../../models/running_activity.dart';
import '../../repositories/activity_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/run_row.dart';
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
                  Text('Run history', style: AppText.headlineLg),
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
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: runs.length,
                    itemBuilder: (context, i) => RunRow(
                      activity: runs[i],
                      showDivider: i < runs.length - 1,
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
