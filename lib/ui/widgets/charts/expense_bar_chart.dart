import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/report_models.dart';

class ExpenseBarChart extends StatelessWidget {
  final List<ChartBucket> buckets;
  final Color barColor;

  const ExpenseBarChart({
    super.key,
    required this.buckets,
    this.barColor = AppColors.tealPrimary,
  });

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No chart data available')),
      );
    }

    final maxPaise = buckets.fold<int>(
      0,
      (prev, b) => max(prev, b.amountPaise),
    );
    final maxY = maxPaise == 0 ? 100000.0 : maxPaise * 1.2;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final labelColor =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return SizedBox(
      height: 210,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (value) => FlLine(
              color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
                  .withValues(alpha: 0.7),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.navyPrimary,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final b = buckets[group.x];
                return BarTooltipItem(
                  '${b.label}\n${CurrencyFormatter.formatPaise(b.amountPaise)}',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                interval: maxY / 4,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      CurrencyFormatter.formatCompactPaise(value.round()),
                      style: TextStyle(fontSize: 10, color: labelColor),
                      textAlign: TextAlign.right,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      buckets[idx].label,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(buckets.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: buckets[i].amountPaise.toDouble(),
                  color: barColor,
                  width: buckets.length > 8 ? 12 : 18,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: barColor.withValues(alpha: 0.08),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
