import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/progress_chart.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../utils/home_format.dart';
import '../../viewmodels/home_viewmodel.dart';
import '../../widgets/pressable_scale.dart';

const _chartHeight = 190.0;

/// Width kept free for the y-axis labels of both charts.
const _yAxisWidth = 44.0;

/// Home "Progress": Week | Month, Distance | Pace | Runs, and one chart.
class ProgressSection extends StatelessWidget {
  const ProgressSection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final series = vm.progress;

    final String state;
    final Widget body;
    if (!vm.hasRuns) {
      state = 'no-runs';
      body = const _Message('Your chart will appear after your first run.');
    } else if (series.isEmpty) {
      state = 'empty-period';
      body = const _Message('No runs in this period.');
    } else {
      state = 'chart';
      body = vm.metric == ProgressMetric.pace
          ? _PaceChart(series: series)
          : _BarProgress(series: series, metric: vm.metric);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Text('Progress', style: AppText.headlineSm),
              const Spacer(),
              _PeriodToggle(
                period: vm.period,
                onChanged: context.read<HomeViewModel>().selectPeriod,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final m in ProgressMetric.values)
              _MetricChip(
                label: switch (m) {
                  ProgressMetric.distance => 'Distance',
                  ProgressMetric.pace => 'Pace',
                  ProgressMetric.runs => 'Runs',
                },
                selected: vm.metric == m,
                onTap: () => context.read<HomeViewModel>().selectMetric(m),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (vm.hasRuns)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(progressSummary(series, vm.metric),
                style: AppText.bodySm),
          ),
        _ChartArea(
          switchKey: '${vm.period.name}-${vm.metric.name}-$state',
          child: body,
        ),
      ],
    );
  }
}

/// The chart, or a short message, in a box of one fixed height so that
/// switching between them moves nothing. A new [switchKey] (another period,
/// metric or kind of content) fades the old content out and the new one in; a
/// new bar chart also lets its bars rise while it fades in ([_BarProgress]).
/// New data under the same key keeps the same chart, so fl_chart moves the
/// bars itself and no second animation is added on top.
class _ChartArea extends StatefulWidget {
  const _ChartArea({required this.switchKey, required this.child});

  final String switchKey;
  final Widget child;

  @override
  State<_ChartArea> createState() => _ChartAreaState();
}

class _ChartAreaState extends State<_ChartArea> {
  // AnimatedSwitcher keeps a leaving child in the tree until its fade is done.
  // Going back to a selection that is still fading out would then put two
  // children with the same key side by side (a debug assertion), so every
  // change of switchKey gets a key of its own.
  int _generation = 0;

  @override
  void didUpdateWidget(_ChartArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.switchKey != widget.switchKey) _generation++;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _chartHeight,
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.medium),
        switchInCurve: AppMotion.curve,
        switchOutCurve: AppMotion.curve,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(key: ValueKey(_generation), child: widget.child),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(text, style: AppText.bodySm),
      );
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.period, required this.onChanged});

  final ProgressPeriod period;
  final ValueChanged<ProgressPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.hairline,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            label: 'Week',
            selected: period == ProgressPeriod.week,
            onTap: () => onChanged(ProgressPeriod.week),
          ),
          _Segment(
            label: 'Month',
            selected: period == ProgressPeriod.month,
            onTap: () => onChanged(ProgressPeriod.month),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      builder: (context, tap) => GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: AppText.labelUnit.copyWith(
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      builder: (context, tap) => GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.ink : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: selected ? AppColors.ink : AppColors.hairline),
          ),
          child: Text(
            label,
            style: AppText.labelUnit.copyWith(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

// --- Shared chart pieces ----------------------------------------------------------

const _noTitles = AxisTitles(sideTitles: SideTitles(showTitles: false));

FlLine _gridLine(double _) =>
    const FlLine(color: AppColors.hairline, strokeWidth: 1);

/// A y-axis label. It stays on one line and shrinks when it is wider than the
/// space of the axis ("12.5 km", "40'00\"" with a large system font) instead
/// of wrapping into the label below it.
Widget _yText(String text) => Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: AppText.bodySm.copyWith(fontSize: 11),
          ),
        ),
      ),
    );

/// x-axis label for bucket [i]. In the month window only every 7th day
/// (counting back from today) gets a label so they do not collide.
Widget _xText(ProgressSeries series, int i) {
  final n = series.buckets.length;
  if (i < 0 || i >= n) return const SizedBox.shrink();
  final month = series.period == ProgressPeriod.month;
  if (month && (n - 1 - i) % 7 != 0) return const SizedBox.shrink();
  final today = i == series.todayIndex;
  return Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      series.buckets[i].label,
      style: AppText.bodySm.copyWith(
        fontSize: 12,
        color: today ? AppColors.primaryDark : AppColors.muted,
        fontWeight: today ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
  );
}

TextStyle get _tooltipStyle => AppText.labelCaption
    .copyWith(color: Colors.white, fontWeight: FontWeight.w700);

String _trim(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

/// Label on the pace axis. Unlike [formatPace] it also prints 0 and paces of
/// 99 minutes or more, which the axis reaches when its step is large.
String _axisPace(double secPerKm) {
  final total = secPerKm.round();
  return "${total ~/ 60}'${(total % 60).toString().padLeft(2, '0')}\"";
}

// --- Distance / runs: bars ---------------------------------------------------------

/// Distance or runs per day, as bars.
///
/// A bar chart that has just been built draws its bars at 0 for one frame and
/// then hands fl_chart the real values, so the bars rise once
/// ([AppMotion.long]). Later data for the same chart moves the bars from where
/// they are. With "Remove animations" the first frame has the real values.
class _BarProgress extends StatefulWidget {
  const _BarProgress({required this.series, required this.metric});

  final ProgressSeries series;
  final ProgressMetric metric;

  @override
  State<_BarProgress> createState() => _BarProgressState();
}

class _BarProgressState extends State<_BarProgress> {
  /// Null before the first build, false for the first frame only.
  bool? _risen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_risen != null) return;
    final instant = AppMotion.of(context, AppMotion.long) == Duration.zero;
    _risen = instant;
    if (!instant) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _risen = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final series = widget.series;
    final buckets = series.buckets;
    final values = [for (final b in buckets) b.valueFor(widget.metric) ?? 0];
    final maxValue = values.fold<double>(0, (m, v) => v > m ? v : m);
    final isRuns = widget.metric == ProgressMetric.runs;
    final maxY = isRuns ? runsAxisMax(maxValue.ceil()) : niceAxisMax(maxValue);
    final interval = maxY / 2;
    final risen = _risen ?? true;

    String valueText(double v) => isRuns
        ? '${v.round()} ${v.round() == 1 ? 'run' : 'runs'}'
        : '${formatDistanceKm(v)} km';

    return SizedBox(
      height: _chartHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final barWidth = progressBarWidth(
            constraints.maxWidth - _yAxisWidth,
            buckets.length,
            series.period,
          );
          return BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: interval,
                getDrawingHorizontalLine: _gridLine,
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: _noTitles,
                rightTitles: _noTitles,
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: _yAxisWidth,
                    interval: interval,
                    getTitlesWidget: (value, meta) => _yText(
                      value == 0
                          ? '0'
                          : (isRuns
                              ? '${value.round()}'
                              : '${_trim(value)} km'),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: 1,
                    getTitlesWidget: (value, meta) =>
                        _xText(series, value.round()),
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppColors.primaryDark,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final b = buckets[group.x];
                    // The day's own value, not the height of a rising bar.
                    return BarTooltipItem(
                      '${shortDayLabel(b.date)}\n${valueText(values[group.x])}',
                      _tooltipStyle,
                    );
                  },
                ),
              ),
              barGroups: [
                for (var i = 0; i < buckets.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: risen ? values[i] : 0.0,
                        color: i == series.todayIndex
                            ? AppColors.primary
                            : AppColors.ink,
                        width: barWidth,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(
                            (barWidth * 0.3).clamp(2.0, 6.0).toDouble(),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            duration: AppMotion.of(context, AppMotion.long),
            curve: AppMotion.curve,
          );
        },
      ),
    );
  }
}

// --- Pace: line ------------------------------------------------------------------------

/// Pace per day. Lower = faster; the axis is not inverted, so every number is
/// a plain pace value (same convention and the same fill as the pace chart on
/// the run detail screen). x is shifted by +1 so the first and last points are
/// not clipped.
///
/// The axis covers the running paces ([paceAxisFor]). A day outside it (a
/// walk, a GPS error) is drawn on the edge of the chart with a hollow dot, and
/// its tooltip still shows the real pace.
class _PaceChart extends StatelessWidget {
  const _PaceChart({required this.series});

  final ProgressSeries series;

  @override
  Widget build(BuildContext context) {
    final buckets = series.buckets;
    final paces = <int, double>{}; // bucket index -> pace of that day
    for (var i = 0; i < buckets.length; i++) {
      final pace = buckets[i].paceSecPerKm;
      if (pace != null) paces[i] = pace;
    }
    if (paces.isEmpty) {
      // Runs exist but none has a usable pace (e.g. zero distance).
      return const _Message('No pace data in this period.');
    }
    final axis = paceAxisFor(paces.values);
    final spots = [
      for (final e in paces.entries)
        FlSpot(e.key + 1.0, e.value.clamp(axis.min, axis.max).toDouble()),
    ];
    bool offAxis(FlSpot spot) {
      final pace = paces[spot.x.round() - 1];
      return pace != null && (pace < axis.min || pace > axis.max);
    }

    return SizedBox(
      height: _chartHeight,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: buckets.length + 1.0,
          minY: axis.min,
          maxY: axis.max,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: axis.step,
            getDrawingHorizontalLine: _gridLine,
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: _noTitles,
            rightTitles: _noTitles,
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: _yAxisWidth,
                interval: axis.step,
                getTitlesWidget: (value, meta) => _yText(_axisPace(value)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final i = value.round() - 1;
                  if (value != value.roundToDouble()) {
                    return const SizedBox.shrink();
                  }
                  return _xText(series, i);
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.primaryDark,
              getTooltipItems: (touched) => touched.map((s) {
                final b = buckets[s.x.round() - 1];
                // The day's own pace: s.y is the edge for a day off the axis.
                return LineTooltipItem(
                  '${shortDayLabel(b.date)}\n'
                  '${formatPace(b.paceSecPerKm)} /km',
                  _tooltipStyle,
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: false,
              color: AppColors.primary,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) => offAxis(spot)
                    ? FlDotCirclePainter(
                        radius: 2.5,
                        color: AppColors.surface,
                        strokeWidth: 1.5,
                        strokeColor: AppColors.primary,
                      )
                    : FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.primary,
                        strokeColor: AppColors.primary,
                      ),
              ),
              belowBarData:
                  BarAreaData(show: true, color: AppColors.primaryFill),
            ),
          ],
        ),
        duration: AppMotion.of(context, AppMotion.long),
        curve: AppMotion.curve,
      ),
    );
  }
}
