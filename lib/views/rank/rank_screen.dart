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
import '../../widgets/stat_value.dart';

/// The Rank tab never gets wider than this, so on a tablet the ranking stays
/// a readable column in the middle instead of stretching edge to edge.
const double rankContentMaxWidth = 600;

/// Horizontal padding of every row in the grouped card. The hairlines use it
/// on both sides (the left one also skips the badge column), so they start
/// under the avatar and end exactly where the content ends.
const double _rowPadX = 15;

/// Rank badge (28) plus the gap after it (10): the content of a row starts
/// this far in, and so do its bar and the hairline below it.
const double _badgeColumn = 38;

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
    final hint = nextTargetText(vm.nextTarget);

    Widget? pinned;
    if (vm.status == RankStatus.ready && vm.hasData && !vm.isEmpty) {
      if (own != null && !own.inTopList) {
        pinned = _PinnedOwnCard(own: own, hint: hint);
      } else if (own == null) {
        pinned = _NotRankedCard(onStartRun: onStartRun);
      }
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: rankContentMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: _Header(vm: vm),
            ),
            Expanded(child: _content(context, vm, hint)),
            if (pinned != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: pinned,
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, RankViewModel vm, String? hint) {
    switch (vm.status) {
      case RankStatus.loading:
        return const SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: RankSkeletonCard(),
        );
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

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => vm.load(force: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Could not refresh. Showing the last loaded ranking.',
                style: AppText.bodySm,
              ),
            ),
          RankListCard(
            rows: vm.rows,
            myUid: vm.uid,
            hint: hint,
            leaderTotalKm: vm.leaderTotalKm,
          ),
        ],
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
        Text('Weekly ranking', style: AppText.headlineLg),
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
                resetLabel(week.daysUntilReset),
                style: AppText.labelCaption.copyWith(
                  color: AppColors.primaryDark,
                ),
              ),
            ),
            if (vm.lastWeekLoaded)
              _LastWeekChip(text: lastWeekText(vm.lastWeek)),
          ],
        ),
      ],
    );
  }
}

/// Quiet outline chip with the last-week result. It sits in the same Wrap as
/// the reset chip, so on a narrow phone it drops to its own line.
class _LastWeekChip extends StatelessWidget {
  const _LastWeekChip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.outlineSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.history, size: 14, color: AppColors.muted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelCaption.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// One small muted line that shrinks instead of wrapping or overflowing.
class _OneLine extends StatelessWidget {
  const _OneLine({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text, maxLines: 1, softWrap: false, style: AppText.bodySm),
    );
  }
}

// --- The grouped list ----------------------------------------------------------

/// One rounded white surface that holds a group of rows. The clip keeps the
/// highlighted row inside the rounded corners; the shadow stays outside it.
class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.amberBorder),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: child,
        ),
      ),
    );
  }
}

/// Hairline between two rows: starts where the avatar starts and ends at the
/// same right padding as the content.
class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: _rowPadX + _badgeColumn,
      endIndent: _rowPadX,
      color: AppColors.hairline,
    );
  }
}

/// This week's ranking as one grouped card. Pure data in, no providers, so it
/// can be tested at any width.
///
/// The runner's own row ([myUid]) is highlighted and carries [hint]. Bars are
/// relative to [leaderTotalKm] (the rank-1 total); null draws no bars.
class RankListCard extends StatelessWidget {
  const RankListCard({
    super.key,
    required this.rows,
    required this.myUid,
    this.hint,
    this.leaderTotalKm,
  });

  final List<RankedEntry> rows;
  final String myUid;
  final String? hint;
  final double? leaderTotalKm;

  @override
  Widget build(BuildContext context) {
    final leader = leaderTotalKm;
    return _GroupedCard(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            _RankRow(
              row: rows[i],
              isMe: rows[i].uid == myUid,
              hint: rows[i].uid == myUid ? hint : null,
              barFraction: leader == null
                  ? null
                  : rankBarFraction(rows[i].totalDistanceKm, leader),
            ),
            // No hairline next to the highlighted row: it has its own outline.
            if (i < rows.length - 1 &&
                rows[i].uid != myUid &&
                rows[i + 1].uid != myUid)
              const _RowDivider(),
          ],
        ],
      ),
    );
  }
}

/// Same card with grey placeholder rows, shown while the ranking loads.
class RankSkeletonCard extends StatelessWidget {
  const RankSkeletonCard({super.key, this.rows = 6});
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading the ranking',
      child: ExcludeSemantics(
        child: _GroupedCard(
          child: Column(
            children: [
              for (var i = 0; i < rows; i++) ...[
                const _SkeletonRow(),
                if (i < rows - 1) const _RowDivider(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  static Widget _block(double w, double h, {bool circle = false}) => Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: AppColors.hairline,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _rowPadX, vertical: 10),
      child: Column(
        children: [
          Row(
            children: [
              _block(28, 28, circle: true),
              const SizedBox(width: 10),
              _block(36, 36, circle: true),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _block(120, 14),
                ),
              ),
              const SizedBox(width: 8),
              _block(64, 20),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: _badgeColumn),
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairline,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.row,
    required this.isMe,
    this.hint,
    this.barFraction,
  });

  final RankedEntry row;
  final bool isMe;

  /// Share of the rank-1 total (0..1); null = no bar.
  final double? barFraction;

  /// Next-rank line, only for the runner's own row.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final name = row.displayName.isEmpty ? 'Runner' : row.displayName;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _RankBadge(rank: row.rank),
            const SizedBox(width: 10),
            _Avatar(name: name, filled: isMe, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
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
                  if (hint != null) _OneLine(text: hint!),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _Distance(km: row.totalDistanceKm),
          ],
        ),
        if (barFraction != null) ...[
          const SizedBox(height: 6),
          // Starts under the avatar, like the divider.
          Padding(
            padding: const EdgeInsets.only(left: _badgeColumn),
            child: _ProportionBar(
              fraction: barFraction!,
              color: row.rank == 1 || isMe
                  ? AppColors.primary
                  : AppColors.outlineVariant,
            ),
          ),
        ],
      ],
    );

    if (!isMe) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: _rowPadX, vertical: 10),
        child: content,
      );
    }
    // Inset highlight, 9 px from the card edge (roughly concentric with the
    // card's 24 px corners) and 5 px from the neighbouring rows. Horizontally
    // margin 9 + border 1.5 + padding 4.5 = _rowPadX, so its content lines up
    // with the other rows; vertically it is 6 px taller than they are.
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 6.5),
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: content,
    );
  }
}

/// 4 px bar under a row: how far this runner is from the leader. Decorative,
/// so it is hidden from screen readers (the distance is already read out).
class _ProportionBar extends StatelessWidget {
  const _ProportionBar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 4,
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: AppColors.hairline),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0).toDouble(),
                  heightFactor: 1,
                  child: ColoredBox(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ranks 1-3 get a solid medal circle (by rank value, so a tie shares it);
/// everything else is a plain number.
class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final medal = medalForRank(rank);
    final (Color? fill, Color textColor) = switch (medal) {
      RankMedal.gold => (AppColors.medalGold, AppColors.ink),
      RankMedal.silver => (AppColors.medalSilver, AppColors.ink),
      RankMedal.bronze => (AppColors.medalBronze, Colors.white),
      null => (null, AppColors.muted),
    };
    return Semantics(
      label: rankBadgeLabel(rank),
      excludeSemantics: true,
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: fill == null
            ? null
            : BoxDecoration(color: fill, shape: BoxShape.circle),
        child: Text(
          '$rank',
          style: AppText.headlineSm.copyWith(
            fontSize: 14,
            color: textColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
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
    // The initial is decoration: the name is read out right next to it.
    return ExcludeSemantics(
      child: Container(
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
        'You',
        style: AppText.labelCaption.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// "58.40 km": never wraps, and shrinks instead of squeezing the name when it
/// is very long (at most 120 px wide).
class _Distance extends StatelessWidget {
  const _Distance({required this.km});
  final double km;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: StatValue(
        value: formatDistanceKm(km),
        valueStyle: AppText.number(24),
        unit: 'km',
        alignment: Alignment.centerRight,
      ),
    );
  }
}

/// Own place when the runner is not in the visible list. Sits below the
/// list (not on top of it), above the bottom navigation.
class _PinnedOwnCard extends StatelessWidget {
  const _PinnedOwnCard({required this.own, this.hint});
  final OwnStanding own;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final name = own.entry.displayName.isEmpty
        ? 'Runner'
        : own.entry.displayName;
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                if (hint != null) _OneLine(text: hint!),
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
                Text(
                  'Record a run to join the ranking.',
                  style: AppText.bodySm,
                ),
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
              child: const Icon(
                Icons.leaderboard_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No runs this week yet',
              textAlign: TextAlign.center,
              style: AppText.headlineMd,
            ),
            const SizedBox(height: 6),
            Text(
              "Record a run to join this week's ranking",
              textAlign: TextAlign.center,
              style: AppText.bodyMuted,
            ),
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
              child: const Icon(
                Icons.cloud_off_outlined,
                size: 32,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 16),
            Text("Couldn't load the ranking", style: AppText.headlineMd),
            const SizedBox(height: 6),
            Text(
              'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: AppText.bodyMuted,
            ),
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
