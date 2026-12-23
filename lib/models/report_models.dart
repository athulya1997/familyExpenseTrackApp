import 'category_model.dart';
import 'expense_model.dart';
import 'family_member_model.dart';
import 'settlement_model.dart';

enum ReportPeriodType {
  daily,
  weekly,
  monthly,
  yearly,
  member,
  category;

  String get label {
    switch (this) {
      case ReportPeriodType.daily:
        return 'Daily';
      case ReportPeriodType.weekly:
        return 'Weekly';
      case ReportPeriodType.monthly:
        return 'Monthly';
      case ReportPeriodType.yearly:
        return 'Yearly';
      case ReportPeriodType.member:
        return 'Member';
      case ReportPeriodType.category:
        return 'Category';
    }
  }
}

class MemberBalance {
  final FamilyMember member;
  final int totalPaidPaise;
  final int totalSharePaise;
  final int settlementsPaidPaise;
  final int settlementsReceivedPaise;
  final int pendingOutgoingPaise;
  final int pendingIncomingPaise;

  const MemberBalance({
    required this.member,
    required this.totalPaidPaise,
    required this.totalSharePaise,
    required this.settlementsPaidPaise,
    required this.settlementsReceivedPaise,
    this.pendingOutgoingPaise = 0,
    this.pendingIncomingPaise = 0,
  });

  /// Net balance in paise after confirmed settlements.
  /// Positive => others owe this member. Negative => this member owes others.
  int get netBalancePaise =>
      (totalPaidPaise - totalSharePaise) +
      settlementsPaidPaise -
      settlementsReceivedPaise;

  /// Raw balance before any settlements.
  int get rawBalancePaise => totalPaidPaise - totalSharePaise;
}

class DebtTransfer {
  final FamilyMember fromMember;
  final FamilyMember toMember;
  final int amountPaise;

  const DebtTransfer({
    required this.fromMember,
    required this.toMember,
    required this.amountPaise,
  });
}

class CategoryBreakdownItem {
  final ExpenseCategory category;
  final int totalPaise;
  final int expenseCount;
  final double percentage;

  const CategoryBreakdownItem({
    required this.category,
    required this.totalPaise,
    required this.expenseCount,
    required this.percentage,
  });
}

class ChartBucket {
  final String label;
  final int amountPaise;

  const ChartBucket({required this.label, required this.amountPaise});
}

class ExpenseReportData {
  final String title;
  final String subtitle;
  final ReportPeriodType periodType;
  final DateTime startDate;
  final DateTime endDate;
  final int totalPaise;
  final List<Expense> expenses;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<MemberBalance> memberBalances;
  final List<DebtTransfer> suggestedSettlements;
  final List<Settlement> settlements;
  final List<ChartBucket> chartBuckets;
  final Map<String, FamilyMember> memberMap;
  final Map<String, ExpenseCategory> categoryMap;

  const ExpenseReportData({
    required this.title,
    required this.subtitle,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.totalPaise,
    required this.expenses,
    required this.categoryBreakdown,
    required this.memberBalances,
    required this.suggestedSettlements,
    required this.settlements,
    required this.chartBuckets,
    required this.memberMap,
    required this.categoryMap,
  });
}
