import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/prediction.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../utils/home_format.dart';
import '../../utils/rank_format.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../viewmodels/profile_store.dart';
import '../../domain/weekly_goal.dart';
import '../../widgets/animated_fill_bar.dart';
import '../../widgets/animated_number.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/pressable_scale.dart';
import '../../widgets/run_row.dart';
import '../../widgets/stat_value.dart';
import '../history/activity_detail_screen.dart';
import '../history/history_screen.dart';
import '../profile/edit_profile_flow.dart';
import 'progress_section.dart';

/// Home tab: this week, race predictions, recent runs, progress chart.
///
/// [isActive] is true while the tab is selected.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key, required this.isActive, required this.onStartRun});

  final bool isActive;
  final VoidCallback onStartRun;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final HomeViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = HomeViewModel(uid: context.read<ProfileStore>().profile.uid)
      ..start();
  }

  @override
  void didUpdateWidget(HomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _vm.refreshClock();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HomeViewModel>.value(
      value: _vm,
      child: _HomeBody(onStartRun: widget.onStartRun),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.onStartRun});
  final VoidCallback onStartRun;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(homeDateLabel(vm.now), style: AppText.bodySm),
        const SizedBox(height: 2),
        Text('Home', style: AppText.headlineLg),
        const SizedBox(height: 16),
        if (vm.status == HomeStatus.loading)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (vm.status == HomeStatus.error)
          _ErrorBlock(onRetry: vm.start)
        else ...[
          const _WeekSection(),
          const SizedBox(height: 28),
          _PredictionSection(onStartRun: onStartRun),
          const SizedBox(height: 28),
          const _RecentSection(),
          const SizedBox(height: 28),
          const ProgressSection(),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          Text(title, style: AppText.headlineSm),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

const _hairline = Divider(height: 1, thickness: 1, color: AppColors.hairline);

// --- This week --------------------------------------------------------------

class _WeekSection extends StatelessWidget {
  const _WeekSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final w = vm.weekStats;
    final pace = w.avgPaceSecPerKm;
    final goalKm = context.watch<ProfileStore>().profile.weeklyGoalKm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'This week',
          trailing: Text(weekRangeLabel(vm.week), style: AppText.bodySm),
        ),
        AnimatedNumber(
          value: w.totalKm,
          builder: (context, km) => StatValue(
            value: km.toStringAsFixed(1),
            valueStyle: AppText.number(72),
            unit: 'km',
            unitStyle: AppText.number(24, color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 8),
        _GoalRow(weekKm: w.totalKm, goalKm: goalKm),
        const SizedBox(height: 4),
        _hairline,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Stat(
                  label: 'Runs',
                  first: true,
                  child: StatValue(value: '${w.runCount}', valueStyle: _statValue),
                ),
              ),
              const _VerticalHairline(),
              Expanded(
                child: _Stat(
                  label: 'Avg pace',
                  child: StatValue(
                    value: pace == null ? '--' : formatPace(pace),
                    valueStyle: _statValue,
                    unit: pace == null ? null : '/km',
                  ),
                ),
              ),
              const _VerticalHairline(),
              Expanded(
                child: _Stat(
                  label: 'Streak',
                  child: StatValue(
                    value: '${vm.streak.days}',
                    valueStyle: _statValue,
                    unit: streakUnit(vm.streak.days),
                    trailing: Icon(
                      Icons.local_fire_department,
                      size: 16,
                      color: vm.streak.days > 0
                          ? AppColors.primary
                          : AppColors.outlineVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _hairline,
        const SizedBox(height: 12),
        _WeekStrip(daily: vm.weekDaily, todayIndex: vm.todayIndex),
        const SizedBox(height: 12),
        _hairline,
      ],
    );
  }
}

TextStyle get _statValue => AppText.number(30);

/// Weekly goal under the week distance: progress bar and "12.4 / 20 km",
/// "Goal reached" (sage), or a link to set one.
class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.weekKm, required this.goalKm});

  final double weekKm;
  final double? goalKm;

  @override
  Widget build(BuildContext context) {
    final goal = goalKm;
    if (goal == null) {
      return PressableScale(
        onTap: () => openEditProfile(context),
        builder: (context, tap) => InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Set a weekly goal', style: AppText.link),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right,
                    size: 18, color: AppColors.primaryDark),
              ],
            ),
          ),
        ),
      );
    }

    final p = goalProgress(weekKm, goal);
    final color = p.reached ? AppColors.secondary : AppColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedFillBar(fraction: p.fraction, color: color, height: 6),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (p.reached) ...[
                const Icon(Icons.check_circle,
                    size: 16, color: AppColors.secondary),
                const SizedBox(width: 4),
              ],
              Text(
                goalProgressLabel(weekKm, goal),
                maxLines: 1,
                softWrap: false,
                style: AppText.bodySm.copyWith(
                  color: p.reached ? AppColors.secondary : AppColors.muted,
                  fontWeight: p.reached ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.child, this.first = false});

  final String label;
  final Widget child;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(first ? 0 : 12, 12, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.labelUnit),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, margin: const EdgeInsets.symmetric(vertical: 12),
          color: AppColors.hairline);
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.daily, required this.todayIndex});

  final List<double> daily;
  final int todayIndex;

  static const _initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _maxBar = 40.0;

  @override
  Widget build(BuildContext context) {
    final maxKm = daily.fold<double>(0, (m, v) => v > m ? v : m);
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (daily[i] > 0 && maxKm > 0)
                    Container(
                      width: 12,
                      height: 8 + (_maxBar - 8) * (daily[i] / maxKm),
                      decoration: BoxDecoration(
                        color: i == todayIndex
                            ? AppColors.primary
                            : AppColors.ink,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                    )
                  else
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 2),
                      decoration: const BoxDecoration(
                        color: AppColors.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    _initials[i],
                    style: AppText.bodySm.copyWith(
                      fontWeight:
                          i == todayIndex ? FontWeight.w700 : FontWeight.w400,
                      color: i == todayIndex
                          ? AppColors.primaryDark
                          : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// --- Race predictions ----------------------------------------------------------

class _PredictionSection extends StatelessWidget {
  const _PredictionSection({required this.onStartRun});
  final VoidCallback onStartRun;

  @override
  Widget build(BuildContext context) {
    final outcome = context.watch<HomeViewModel>().prediction;
    final has = outcome.status != PredictionStatus.notEnoughData;
    final personal = outcome.status == PredictionStatus.personal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Race predictions',
          trailing: IconButton(
            tooltip: 'How estimates work',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.info_outline,
                size: 20, color: AppColors.muted),
            onPressed: () => showEstimateInfo(context),
          ),
        ),
        if (has) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < outcome.predictions.length; i++) ...[
                  if (i > 0) const _VerticalHairline(),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i > 0 ? 16 : 0),
                      child: _RaceTime(p: outcome.predictions[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            predictionCaption(outcome),
            style: AppText.bodySm.copyWith(
              color: personal ? AppColors.primaryDark : AppColors.muted,
              fontWeight: personal ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ] else ...[
          Text(
            'Record a run of 2 km or more to see your 5K and 10K estimates.',
            style: AppText.bodySm,
          ),
          const SizedBox(height: 16),
          PillButton(
            label: 'Start a run',
            trailingIcon: Icons.play_arrow,
            onPressed: onStartRun,
          ),
        ],
        const SizedBox(height: 12),
        _hairline,
      ],
    );
  }
}

class _RaceTime extends StatelessWidget {
  const _RaceTime({required this.p});
  final RacePrediction p;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${p.distanceKm.round()}K', style: AppText.labelUnit),
          const SizedBox(height: 6),
          StatValue(
            value: formatDuration(p.seconds),
            valueStyle: AppText.number(44),
          ),
        ],
      ),
    );
  }
}

/// Explains the two estimates. Keep this text in line with the real
/// algorithm (domain/prediction.dart) and the "Prediction spec" in STATUS.md.
void showEstimateInfo(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How estimates work', style: AppText.headlineMd),
            const SizedBox(height: 12),
            Text(
              'General estimate: JRun takes your best run of 2 km or longer '
              'and scales it to 5 km and 10 km with the Riegel formula (time '
              'grows with distance to the power of 1.06).',
              style: AppText.bodyMd,
            ),
            const SizedBox(height: 12),
            Text(
              'Personal estimate: after 5 runs of 1 km or longer, JRun fits a '
              'line through your own runs (distance against time) to learn '
              'how much you slow down as the distance grows, and scales your '
              'best run with that instead of 1.06. The line is pulled toward '
              'the Riegel formula, so a few similar runs cannot give extreme '
              'results.',
              style: AppText.bodyMd,
            ),
            const SizedBox(height: 12),
            Text(
              'Estimates are a guide. Only runs from the last 60 days are '
              'used, and training runs are usually slower than race effort, '
              'so a real race can be faster.',
              style: AppText.bodyMuted,
            ),
            const SizedBox(height: 20),
            PillButton(label: 'Got it', onPressed: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    ),
  );
}

// --- Recent runs -------------------------------------------------------------------

class _RecentSection extends StatelessWidget {
  const _RecentSection();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final runs = vm.recent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Recent runs',
          trailing: runs.isEmpty
              ? null
              : TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => HistoryScreen(uid: vm.uid)),
                  ),
                  child: Text('See all', style: AppText.link),
                ),
        ),
        if (runs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('No runs yet.', style: AppText.bodySm),
          )
        else
          for (var i = 0; i < runs.length; i++)
            RunRow(
              activity: runs[i],
              showDivider: i < runs.length - 1,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ActivityDetailScreen(uid: vm.uid, activity: runs[i]),
                ),
              ),
            ),
      ],
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Text("Couldn't load your runs", style: AppText.headlineMd),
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
    );
  }
}
