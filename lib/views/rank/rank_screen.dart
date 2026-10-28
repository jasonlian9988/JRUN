import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/leaderboard_rules.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../utils/rank_format.dart';
import '../../viewmodels/profile_store.dart';
import '../../viewmodels/rank_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

/// Rank tab: this week's top 50 by distance.
///
/// [isActive] is true while the tab is selected; the data is (re)loaded
/// when the tab becomes active, not at app start.
class RankScreen extends StatefulWidget {
  const RankScreen({
    super.key,
    required this.isActive,
    required this.onStartRun,
  });

  final bool isActive;
  final VoidCallback onStartRun;

  @override
  State<RankScreen> createState() => _RankScreenState();
}

class _RankScreenState extends State<RankScreen> {
  late final RankViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = RankViewModel(uid: context.read<ProfileStore>().profile.uid);
    if (widget.isActive) _vm.load();
  }

  @override
  void didUpdateWidget(RankScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _vm.load();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RankViewModel>.value(
      value: _vm,
      child: _RankBody(onStartRun: widget.onStartRun),
    );
  }
}

class _RankBody extends StatelessWidget {
  const _RankBody({required this.onStartRun});
  final VoidCallback onStartRun;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RankViewModel>();
    final own = vm.own;

    Widget? pinned;
    if (vm.status == RankStatus.ready && vm.hasData && !vm.isEmpty) {
      if (own != null && !own.inTopList) {
        pinned = _PinnedOwnCard(own: own);
      } else if (own == null) {
        pinned = _NotRankedCard(onStartRun: onStartRun);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: _Header(vm: vm),
        ),
        Expanded(child: _content(context, vm)),
        if (pinned != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: pinned,
          ),
      ],
    );
  }

  Widget _content(BuildContext context, RankViewModel vm) {
    switch (vm.status) {
      case RankStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case RankStatus.error:
        return _ErrorState(onRetry: () => vm.load(force: true));
      case RankStatus.ready:
        break;
    }

    if (vm.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => vm.load(force: true),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(child: _EmptyState(onStartRun: onStartRun)),
            ),
          ),
        ),
      );
    }

    final showStale = vm.error != null;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => vm.load(force: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: vm.rows.length + (showStale ? 1 : 0),
        itemBuilder: (context, i) {
          if (showStale) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Could not refresh. Showing the last loaded ranking.',
                  style: AppText.bodySm,
                ),
              );
            }
            i -= 1;
          }
          final row = vm.rows[i];
          return _RankRow(row: row, isMe: row.uid == vm.uid);
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.vm});
  final RankViewModel vm;

  @override
  Widget build(BuildContext context) {
    final week = vm.week;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weekly Ranking', style: AppText.headlineLg),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(weekRangeLabel(week), style: AppText.bodyMuted),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.tint,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.avatarBorder),
              ),
              child: Text(
                resetLabel(week.daysUntilReset).toUpperCase(),
                style: AppText.labelCaption.copyWith(
                  color: AppColors.primaryDark,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.row, required this.isMe});

  final RankedEntry row;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final name = row.displayName.isEmpty ? 'Runner' : row.displayName;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isMe ? AppColors.tint : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMe ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          _RankBadge(rank: row.rank),
          const SizedBox(width: 10),
          _Avatar(name: name, filled: isMe, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodyMd.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 6),
                  const _YouChip(),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Distance(km: row.totalDistanceKm),
        ],
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final top = rank <= 3;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: top ? AppColors.tint : Colors.transparent,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$rank',
        style: AppText.headlineSm.copyWith(
          fontSize: 14,
          color: top ? AppColors.primaryDark : AppColors.muted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.filled, required this.size});

  final String name;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : AppColors.surfaceLow,
        shape: BoxShape.circle,
      ),
      child: Text(
        initialsFor(name),
        style: AppText.bodyMd.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
          color: filled ? Colors.white : AppColors.primaryDark,
        ),
      ),
    );
  }
}

class _YouChip extends StatelessWidget {
  const _YouChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.avatarBorder,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'YOU',
        style: AppText.labelCaption.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w700,
          fontSize: 9,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// "58.40 KM" on one line (never wraps the unit under the number).
class _Distance extends StatelessWidget {
  const _Distance({required this.km});
  final double km;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          formatDistanceKm(km),
          maxLines: 1,
          softWrap: false,
          style: AppText.telemetrySm.copyWith(fontSize: 20, height: 24 / 20),
        ),
        const SizedBox(width: 3),
        Text('KM', softWrap: false, style: AppText.labelUnit),
      ],
    );
  }
}

/// Own place when the runner is not in the visible list. Sits below the
/// list (not on top of it), above the bottom navigation.
class _PinnedOwnCard extends StatelessWidget {
  const _PinnedOwnCard({required this.own});
  final OwnStanding own;

  @override
  Widget build(BuildContext context) {
    final name =
        own.entry.displayName.isEmpty ? 'Runner' : own.entry.displayName;
    final rank = own.rank;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary, width: 1.5),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          _Avatar(name: name, filled: true, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    rank == null ? 'Rank unavailable' : 'Your rank #$rank',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headlineSm,
                  ),
                ),
                const SizedBox(width: 6),
                const _YouChip(),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Distance(km: own.entry.totalDistanceKm),
        ],
      ),
    );
  }
}

/// Other people have run this week but the signed-in runner has not.
class _NotRankedCard extends StatelessWidget {
  const _NotRankedCard({required this.onStartRun});
  final VoidCallback onStartRun;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("You haven't run this week", style: AppText.headlineSm),
                const SizedBox(height: 2),
                Text('Record a run to join the ranking.',
                    style: AppText.bodySm),
              ],
            ),
          ),
          TextButton(
            onPressed: onStartRun,
            child: Text('Start a run', style: AppText.link),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onStartRun});
  final VoidCallback onStartRun;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.amberBorder),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.leaderboard_outlined,
                  size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text('No runs this week yet',
                textAlign: TextAlign.center, style: AppText.headlineMd),
            const SizedBox(height: 6),
            Text("Record a run to join this week's ranking",
                textAlign: TextAlign.center, style: AppText.bodyMuted),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: PillButton(
                label: 'Start a run',
                trailingIcon: Icons.play_arrow,
                onPressed: onStartRun,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_outlined,
                  size: 32, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 16),
            Text("Couldn't load the ranking", style: AppText.headlineMd),
            const SizedBox(height: 6),
            Text('Check your connection and try again.',
                textAlign: TextAlign.center, style: AppText.bodyMuted),
            const SizedBox(height: 20),
            SizedBox(
              width: 200,
              child: PillButton(label: 'Try again', onPressed: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}
