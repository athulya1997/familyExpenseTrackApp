import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../expenses/add_edit_expense_screen.dart';
import '../expenses/expenses_list_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import 'dashboard_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  void _goToTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pages = [
      DashboardScreen(
        onViewAllExpenses: () => _goToTab(1),
        onAddExpense: () => _goToTab(2),
      ),
      const ExpensesListScreen(),
      AddEditExpenseScreen(
        onSavedNavigateHome: () => _goToTab(0),
      ),
      const ReportsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _goToTab,
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        indicatorColor: AppColors.tealPrimary.withValues(alpha: 0.16),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.tealPrimary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon:
                Icon(Icons.receipt_long_rounded, color: AppColors.tealPrimary),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.add_circle_outline_rounded,
              color: AppColors.tealPrimary,
              size: 28,
            ),
            selectedIcon: Icon(
              Icons.add_circle_rounded,
              color: AppColors.tealPrimary,
              size: 30,
            ),
            label: 'Add Expense',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon:
                Icon(Icons.bar_chart_rounded, color: AppColors.tealPrimary),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon:
                Icon(Icons.person_rounded, color: AppColors.tealPrimary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
