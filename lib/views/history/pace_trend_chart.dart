import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../domain/run_detail.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/format.dart';

const _fillTint = Color(0x2EDE8A46); // primary @ 18%, matching AppColors' convention.

/// Pace per kilometre as a filled trend line. Lower = faster; the axis is
/// not inverted, so every number on screen still reads as a plain
/// `formatSplitPace` value.
class PaceTrendChart extends StatelessWidget {
  const PaceTrendChart({super.key, required this.rows});

  final List<KmSplit> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.length < 2) return const SizedBox.shrink();
    final paces = rows.map((r) => r.paceSecPerKm).toList();
    final minPace = paces.reduce((a, b) => a < b ? a : b);
    final maxPace = paces.reduce((a, b) => a > b ? a : b);
    final pad = ((maxPace - minPace) * 0.2).clamp(5.0, 60.0).toDouble();
    final minY = (minPace - pad).clamp(0.0, double.infinity).toDouble();
    final maxY = maxPace + pad;

    return SizedBox(
      height: 160,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: rows.length.toDouble(),
          minY: minY,
          maxY: maxY,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final i = value.round();
                  if (i < 1 || i > rows.length || i != value) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('$i', style: AppText.labelCaption),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.primaryDark,
              getTooltipItems: (spots) => spots.map((s) {
                return LineTooltipItem(
                  'Km ${s.x.round()}\n${formatSplitPace(s.y.round())}/km',
                  AppText.labelCaption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (final r in rows)
                  FlSpot(r.index.toDouble(), r.paceSecPerKm),
              ],
              isCurved: true,
              curveSmoothness: 0.2,
              color: AppColors.primary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: _fillTint),
            ),
          ],
        ),
      ),
    );
  }
}
