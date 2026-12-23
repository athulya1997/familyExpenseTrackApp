import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/report_models.dart';

class CategoryPieChart extends StatefulWidget {
  final List<CategoryBreakdownItem> items;

  const CategoryPieChart({super.key, required this.items});

  @override
  State<CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<CategoryPieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No category data for this period')),
      );
    }

    final topItems = widget.items.take(6).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (!event.isInterestedForInteractions ||
                        response == null ||
                        response.touchedSection == null) {
                      _touchedIndex = -1;
                      return;
                    }
                    _touchedIndex =
                        response.touchedSection!.touchedSectionIndex;
                  });
                },
              ),
              borderData: FlBorderData(show: false),
              sectionsSpace: 2,
              centerSpaceRadius: 44,
              sections: List.generate(topItems.length, (i) {
                final item = topItems[i];
                final isTouched = i == _touchedIndex;
                return PieChartSectionData(
                  color: item.category.color,
                  value: item.totalPaise.toDouble(),
                  title: '${item.percentage.toStringAsFixed(0)}%',
                  radius: isTouched ? 62 : 52,
                  titleStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_touchedIndex >= 0 && _touchedIndex < topItems.length)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: topItems[_touchedIndex].category.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${topItems[_touchedIndex].category.name}: ${CurrencyFormatter.formatPaise(topItems[_touchedIndex].totalPaise)} (${topItems[_touchedIndex].percentage.toStringAsFixed(1)}%)',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: isDark ? Colors.white : AppColors.navyPrimary,
              ),
            ),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: topItems.map((item) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: item.category.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.category.name} (${CurrencyFormatter.formatCompactPaise(item.totalPaise)})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
