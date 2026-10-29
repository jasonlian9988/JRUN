import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../domain/progress_chart.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';
import '../../utils/home_format.dart';
import '../../viewmodels/home_viewmodel.dart';

const _pastBar = Color(0x66DE8A46); // amber @ 40%
const _chartHeight = 190.0;

/// Home "Progress": Week | Month, Distance | Pace | Runs, and one chart.
class ProgressSection extends StatelessWidget {
  const ProgressSection({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final series = vm.progress;

    final Widget body;
    if (!vm.hasRuns) {
      body = const _Message('Your chart will appear after your first run.');
    } else if (series.isEmpty) {
      body = const _Message('No runs in this period.');
    } else if (vm.metric == ProgressMetric.pace) {
      body = _PaceChart(series: series);
    } else {
      body = _BarProgress(series: series, metric: vm.metric);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Text('Progress',
                  style: AppText.bodyMd
                      .copyWith(fontWeight: FontWeight.w600, fontSize: 15)),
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
        body,
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(text, style: AppText.bodyMuted),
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
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: AppText.bodySm.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.ink : AppColors.muted,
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
    return GestureDetector(
      onTap: onTap,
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
          style: AppText.bodySm.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.ink,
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

Widget _yText(String text) => Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Text(text, style: AppText.labelCaption),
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
      style: AppText.labelCaption.copyWith(
        color: today ? AppColors.ink : AppColors.muted,
        fontWeight: today ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
  );
}

TextStyle get _tooltipStyle => AppText.labelCaption
    .copyWith(color: Colors.white, fontWeight: FontWeight.w700);

String _trim(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

// --- Distance / runs: bars ---------------------------------------------------------

class _BarProgress extends StatelessWidget {
  const _BarProgress({required this.series, required this.metric});

  final ProgressSeries series;
  final ProgressMetric metric;

  @override
  Widget build(BuildContext context) {
    final buckets = series.buckets;
    final values = [for (final b in buckets) b.valueFor(metric) ?? 0];
    final maxValue = values.fold<double>(0, (m, v) => v > m ? v : m);
    final isRuns = metric == ProgressMetric.runs;
    final maxY = isRuns ? runsAxisMax(maxValue.ceil()) : niceAxisMax(maxValue);
    final interval = maxY / 2;
    final month = series.period == ProgressPeriod.month;

    String valueText(double v) => isRuns
        ? '${v.round()} ${v.round() == 1 ? 'run' : 'runs'}'
        : '${formatDistanceKm(v)} km';

    return SizedBox(
      height: _chartHeight,
      child: BarChart(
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
                reservedSize: 44,
                interval: interval,
                getTitlesWidget: (value, meta) => _yText(
                  value == 0
                      ? '0'
                      : (isRuns ? '${value.round()}' : '${_trim(value)} km'),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (value, meta) => _xText(series, value.round()),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.primaryDark,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final b = buckets[group.x];
                return BarTooltipItem(
                  '${shortDayLabel(b.date)}\n${valueText(rod.toY)}',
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
                    toY: values[i],
                    color:
                        i == series.todayIndex ? AppColors.primary : _pastBar,
                    width: month ? 5 : 14,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(month ? 2 : 4),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// --- Pace: line ------------------------------------------------------------------------

/// Pace per day. Lower = faster; the axis is not inverted, so every number is
/// a plain pace value (same convention as the pace chart on the run detail
/// screen). x is shifted by +1 so the first and last points are not clipped.
class _PaceChart extends StatelessWidget {
  const _PaceChart({required this.series});

  final ProgressSeries series;

  @override
  Widget build(BuildContext context) {
    final buckets = series.buckets;
    final spots = <FlSpot>[];
    for (var i = 0; i < buckets.length; i++) {
      final pace = buckets[i].paceSecPerKm;
      if (pace != null) spots.add(FlSpot(i + 1.0, pace));
    }
    if (spots.isEmpty) {
      // Runs exist but none has a usable pace (e.g. zero distance).
      return const _Message('No pace data in this period.');
    }
    final paces = spots.map((s) => s.y);
    final axis = paceAxis(
      paces.reduce((a, b) => a < b ? a : b),
      paces.reduce((a, b) => a > b ? a : b),
    );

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
                reservedSize: 44,
                interval: axis.step,
                getTitlesWidget: (value, meta) => _yText(formatPace(value)),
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
                return LineTooltipItem(
                  '${shortDayLabel(b.date)}\n${formatPace(s.y)} /km',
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
              dotData: const FlDotData(show: true),
            ),
          ],
        ),
      ),
    );
  }
}
