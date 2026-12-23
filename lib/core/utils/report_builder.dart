import '../../models/category_model.dart';
import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';
import '../../models/family_member_model.dart';
import '../../models/report_models.dart';
import '../../models/settlement_model.dart';
import 'date_formatter.dart';
import 'settlement_calculator.dart';

class ReportBuilder {
  ReportBuilder._();

  static ExpenseReportData build({
    required ReportPeriodType periodType,
    required DateTime anchorDate,
    required List<Expense> allExpenses,
    required List<ExpenseSplit> allSplits,
    required List<FamilyMember> members,
    required List<ExpenseCategory> categories,
    required List<Settlement> settlements,
    String? selectedMemberId,
    String? selectedCategoryId,
  }) {
    late DateTime startDate;
    late DateTime endDate;
    late String title;
    late String subtitle;

    switch (periodType) {
      case ReportPeriodType.daily:
        startDate = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);
        endDate = DateTime(
          anchorDate.year,
          anchorDate.month,
          anchorDate.day,
          23,
          59,
          59,
        );
        title = 'Daily Expense Report';
        subtitle = DateFormatter.formatDate(anchorDate);
      case ReportPeriodType.weekly:
        final weekdayOffset = anchorDate.weekday - 1;
        final monday = DateTime(
          anchorDate.year,
          anchorDate.month,
          anchorDate.day,
        ).subtract(Duration(days: weekdayOffset));
        startDate = monday;
        endDate = DateTime(
          monday.year,
          monday.month,
          monday.day + 6,
          23,
          59,
          59,
        );
        title = 'Weekly Expense Report';
        subtitle =
            '${DateFormatter.formatDate(startDate)} - ${DateFormatter.formatDate(endDate)}';
      case ReportPeriodType.monthly:
        startDate = DateTime(anchorDate.year, anchorDate.month, 1);
        endDate = DateTime(anchorDate.year, anchorDate.month + 1, 0, 23, 59, 59);
        title = 'Monthly Expense Report';
        subtitle = DateFormatter.formatMonthYear(anchorDate);
      case ReportPeriodType.yearly:
        startDate = DateTime(anchorDate.year, 1, 1);
        endDate = DateTime(anchorDate.year, 12, 31, 23, 59, 59);
        title = 'Yearly Expense Report';
        subtitle = 'Year ${anchorDate.year}';
      case ReportPeriodType.member:
        startDate = DateTime(anchorDate.year, anchorDate.month, 1);
        endDate = DateTime(anchorDate.year, anchorDate.month + 1, 0, 23, 59, 59);
        final member = members.where((m) => m.id == selectedMemberId).firstOrNull;
        title = 'Individual Member Report';
        subtitle = member != null
            ? '${member.displayName} • ${DateFormatter.formatMonthYear(anchorDate)}'
            : DateFormatter.formatMonthYear(anchorDate);
      case ReportPeriodType.category:
        startDate = DateTime(anchorDate.year, anchorDate.month, 1);
        endDate = DateTime(anchorDate.year, anchorDate.month + 1, 0, 23, 59, 59);
        final cat =
            categories.where((c) => c.id == selectedCategoryId).firstOrNull;
        title = 'Category-wise Report';
        subtitle = cat != null
            ? '${cat.name} • ${DateFormatter.formatMonthYear(anchorDate)}'
            : 'All Categories • ${DateFormatter.formatMonthYear(anchorDate)}';
    }

    final memberMap = {for (final m in members) m.id: m};
    final categoryMap = {for (final c in categories) c.id: c};

    final filteredExpenses = allExpenses.where((e) {
      final inRange =
          !e.expenseDate.isBefore(startDate) && !e.expenseDate.isAfter(endDate);
      if (!inRange) return false;
      if (periodType == ReportPeriodType.member && selectedMemberId != null) {
        final involvedInSplit = allSplits.any(
          (s) => s.expenseId == e.id && s.memberId == selectedMemberId,
        );
        return e.paidByMemberId == selectedMemberId || involvedInSplit;
      }
      if (periodType == ReportPeriodType.category && selectedCategoryId != null) {
        return e.categoryId == selectedCategoryId;
      }
      return true;
    }).toList();

    final expenseIds = filteredExpenses.map((e) => e.id).toSet();
    final filteredSplits =
        allSplits.where((s) => expenseIds.contains(s.expenseId)).toList();

    final totalPaise =
        filteredExpenses.fold<int>(0, (sum, e) => sum + e.amountPaise);

    // Category breakdown
    final catTotals = <String, int>{};
    final catCounts = <String, int>{};
    for (final e in filteredExpenses) {
      catTotals[e.categoryId] = (catTotals[e.categoryId] ?? 0) + e.amountPaise;
      catCounts[e.categoryId] = (catCounts[e.categoryId] ?? 0) + 1;
    }

    final categoryBreakdown = catTotals.entries.map((entry) {
      final cat = categoryMap[entry.key] ??
          ExpenseCategory(
            id: entry.key,
            familyId: '',
            name: 'Other',
            iconKey: 'other',
            colorValue: 0xFF64748B,
            createdBy: '',
            createdAt: DateTime.now(),
          );
      final pct = totalPaise > 0 ? (entry.value * 100.0 / totalPaise) : 0.0;
      return CategoryBreakdownItem(
        category: cat,
        totalPaise: entry.value,
        expenseCount: catCounts[entry.key] ?? 0,
        percentage: pct,
      );
    }).toList()
      ..sort((a, b) => b.totalPaise.compareTo(a.totalPaise));

    final filteredSettlements = settlements.where((s) {
      return !s.createdAt.isBefore(startDate) && !s.createdAt.isAfter(endDate);
    }).toList();

    final memberBalances = SettlementCalculator.calculateMemberBalances(
      members: members,
      expenses: filteredExpenses,
      splits: filteredSplits,
      settlements: settlements,
    );
    final suggestedSettlements =
        SettlementCalculator.simplifyDebts(memberBalances);

    final chartBuckets = _buildChartBuckets(
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      expenses: filteredExpenses,
      categoryBreakdown: categoryBreakdown,
    );

    return ExpenseReportData(
      title: title,
      subtitle: subtitle,
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      totalPaise: totalPaise,
      expenses: filteredExpenses,
      categoryBreakdown: categoryBreakdown,
      memberBalances: memberBalances,
      suggestedSettlements: suggestedSettlements,
      settlements: filteredSettlements,
      chartBuckets: chartBuckets,
      memberMap: memberMap,
      categoryMap: categoryMap,
    );
  }

  static List<ChartBucket> _buildChartBuckets({
    required ReportPeriodType periodType,
    required DateTime startDate,
    required DateTime endDate,
    required List<Expense> expenses,
    required List<CategoryBreakdownItem> categoryBreakdown,
  }) {
    switch (periodType) {
      case ReportPeriodType.daily:
        const labels = ['Morning', 'Afternoon', 'Evening', 'Night'];
        final totals = [0, 0, 0, 0];
        for (final e in expenses) {
          final h = e.expenseDate.hour;
          if (h < 12) {
            totals[0] += e.amountPaise;
          } else if (h < 17) {
            totals[1] += e.amountPaise;
          } else if (h < 21) {
            totals[2] += e.amountPaise;
          } else {
            totals[3] += e.amountPaise;
          }
        }
        return List.generate(
          4,
          (i) => ChartBucket(label: labels[i], amountPaise: totals[i]),
        );

      case ReportPeriodType.weekly:
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        final totals = List<int>.filled(7, 0);
        for (final e in expenses) {
          totals[e.expenseDate.weekday - 1] += e.amountPaise;
        }
        return List.generate(
          7,
          (i) => ChartBucket(label: days[i], amountPaise: totals[i]),
        );

      case ReportPeriodType.monthly:
      case ReportPeriodType.member:
        // Group into 4-5 weekly buckets of the month
        final totals = List<int>.filled(5, 0);
        for (final e in expenses) {
          final weekIdx = ((e.expenseDate.day - 1) ~/ 7).clamp(0, 4);
          totals[weekIdx] += e.amountPaise;
        }
        return List.generate(
          5,
          (i) => ChartBucket(label: 'W${i + 1}', amountPaise: totals[i]),
        );

      case ReportPeriodType.yearly:
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final totals = List<int>.filled(12, 0);
        for (final e in expenses) {
          totals[e.expenseDate.month - 1] += e.amountPaise;
        }
        return List.generate(
          12,
          (i) => ChartBucket(label: months[i], amountPaise: totals[i]),
        );

      case ReportPeriodType.category:
        return categoryBreakdown
            .take(6)
            .map(
              (c) => ChartBucket(
                label: c.category.name.length > 8
                    ? '${c.category.name.substring(0, 7)}.'
                    : c.category.name,
                amountPaise: c.totalPaise,
              ),
            )
            .toList();
    }
  }
}
