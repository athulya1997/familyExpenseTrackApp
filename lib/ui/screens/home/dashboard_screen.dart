import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/report_builder.dart';
import '../../../models/report_models.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/charts/category_pie_chart.dart';
import '../../widgets/charts/expense_bar_chart.dart';
import '../../widgets/common_widgets.dart';
import '../expenses/expense_detail_screen.dart';
import '../family/admin_dashboard_screen.dart';
import '../family/family_members_screen.dart';
import '../notifications/notifications_screen.dart';
import '../settlements/settlements_screen.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback onViewAllExpenses;
  final VoidCallback onAddExpense;

  const DashboardScreen({
    super.key,
    required this.onViewAllExpenses,
    required this.onAddExpense,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final ws = ref.watch(familyWorkspaceProvider);
    final family = ws.activeFamily;
    final isAdmin = ws.isUserAdmin(user?.id);
    final now = DateTime.now();

    final monthlyReport = ReportBuilder.build(
      periodType: ReportPeriodType.monthly,
      anchorDate: now,
      allExpenses: ws.expenses,
      allSplits: ws.splits,
      members: ws.members,
      categories: ws.categories,
      settlements: ws.settlements,
    );

    // 6-month trend buckets
    final sixMonthBuckets = List.generate(6, (idx) {
      final target = DateTime(now.year, now.month - (5 - idx));
      final sum = ws.expenses
          .where(
            (e) =>
                e.expenseDate.year == target.year &&
                e.expenseDate.month == target.month,
          )
          .fold<int>(0, (s, e) => s + e.amountPaise);
      const monthNames = [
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
      return ChartBucket(
        label: monthNames[target.month - 1],
        amountPaise: sum,
      );
    });

    final currMonth = ws.currentMonthExpensesPaise;
    final prevMonth = ws.previousMonthExpensesPaise;
    final monthDiff = currMonth - prevMonth;
    final pendingCount = ws.suggestedSettlements.length +
        ws.settlements.where((s) => !s.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              family?.name ?? 'Family Expense',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            Text(
              '${ws.members.length} members â€¢ INR (â‚¹)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.tealPrimary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Admin Dashboard',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminDashboardScreen(),
                ),
              ),
              icon: const Icon(Icons.admin_panel_settings_rounded),
            ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: const Icon(Icons.notifications_outlined),
              ),
              if (ws.unreadNotificationCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${ws.unreadNotificationCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(familyWorkspaceProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Monthly Expense Summary Hero Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.navyLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navyPrimary.withValues(alpha: 0.22),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${DateFormatter.formatMonthYear(now)} Summary',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tealPrimary.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isAdmin ? 'Admin' : 'Member',
                          style: const TextStyle(
                            color: AppColors.tealAccent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    CurrencyFormatter.formatPaise(currMonth),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    prevMonth == 0
                        ? 'Current month family spending'
                        : (monthDiff >= 0
                            ? '+${CurrencyFormatter.formatPaise(monthDiff)} vs last month'
                            : '-${CurrencyFormatter.formatPaise(monthDiff.abs())} lower than last month'),
                    style: TextStyle(
                      color: AppColors.tealAccent.withValues(alpha: 0.95),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.tealPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: onAddExpense,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Expense'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettlementsScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.handshake_outlined, size: 18),
                          label: const Text('Settle Up'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2x2 Dashboard KPI Grid
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.48,
              children: [
                SummaryKpiCard(
                  title: 'Total Family',
                  value: CurrencyFormatter.formatPaise(ws.totalExpensesPaise),
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: AppColors.navyPrimary,
                  subtitle: '${ws.expenses.length} transactions',
                  onTap: onViewAllExpenses,
                ),
                SummaryKpiCard(
                  title: "Today's Expenses",
                  value: CurrencyFormatter.formatPaise(ws.todayExpensesPaise),
                  icon: Icons.today_rounded,
                  accentColor: AppColors.tealPrimary,
                  subtitle: DateFormatter.formatDate(now),
                  onTap: onViewAllExpenses,
                ),
                SummaryKpiCard(
                  title: 'Total Members',
                  value: '${ws.members.length}',
                  icon: Icons.groups_rounded,
                  accentColor: AppColors.info,
                  subtitle: 'View contributions',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FamilyMembersScreen(),
                    ),
                  ),
                ),
                SummaryKpiCard(
                  title: 'Pending Settlements',
                  value:
                      CurrencyFormatter.formatPaise(ws.pendingSettlementsPaise),
                  icon: Icons.swap_horiz_rounded,
                  accentColor: AppColors.warning,
                  subtitle: '$pendingCount pending',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SettlementsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Category-wise Expense Chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Category Breakdown (${DateFormatter.formatMonthYear(now)})',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CategoryPieChart(items: monthlyReport.categoryBreakdown),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Monthly Expense Chart (Last 6 Months)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Expense Trend (Last 6 Months)',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 14),
                    ExpenseBarChart(
                      buckets: sixMonthBuckets,
                      barColor: AppColors.tealPrimary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Recent Transactions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                TextButton(
                  onPressed: onViewAllExpenses,
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (ws.expenses.isEmpty)
              EmptyStateCard(
                icon: Icons.receipt_long_rounded,
                title: 'No expenses yet',
                subtitle:
                    'Tap "Add Expense" to record your first shared family expense in â‚¹.',
                action: FilledButton(
                  onPressed: onAddExpense,
                  child: const Text('Add First Expense'),
                ),
              )
            else
              ...ws.expenses.take(5).map(
                    (e) => ExpenseListTile(
                      expense: e,
                      category: ws.categoryMap[e.categoryId],
                      paidBy: ws.memberMap[e.paidByMemberId],
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ExpenseDetailScreen(expenseId: e.id),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
