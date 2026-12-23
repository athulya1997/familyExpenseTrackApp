import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/category_model.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../reports/reports_screen.dart';
import '../settlements/settlements_screen.dart';
import 'family_members_screen.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    String selectedIcon = 'gift';
    int selectedColor = AppColors.chartPalette.first.toARGB32();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Custom Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Category Name',
                    hintText: 'e.g. Festival & Puja',
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Icon',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ExpenseCategory.availableIcons.entries.map((e) {
                    final active = selectedIcon == e.key;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedIcon = e.key),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.tealPrimary.withValues(alpha: 0.2)
                              : Colors.transparent,
                          border: Border.all(
                            color: active
                                ? AppColors.tealPrimary
                                : AppColors.lightBorder,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(e.value, size: 20),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Color',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppColors.chartPalette.map((color) {
                    final val = color.toARGB32();
                    final active = selectedColor == val;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedColor = val),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: color,
                        child: active
                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref
                    .read(familyWorkspaceProvider.notifier)
                    .createCategory(
                      name: nameCtrl.text,
                      iconKey: selectedIcon,
                      colorValue: selectedColor,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(familyWorkspaceProvider);
    final user = ref.watch(authControllerProvider).user;

    if (!ws.isUserAdmin(user?.id)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: const Center(
          child: Text('Only Family Admins can access this dashboard.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Admin Control Center')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.navyPrimary, AppColors.navyLight],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ws.activeFamily?.name ?? 'Family'} Admin Panel',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Total Tracked: ${CurrencyFormatter.formatPaise(ws.totalExpensesPaise)} across ${ws.expenses.length} expenses & ${ws.members.length} members.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick Admin Actions
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.55,
            children: [
              SummaryKpiCard(
                title: 'Members & Roles',
                value: '${ws.members.length} Active',
                icon: Icons.manage_accounts_rounded,
                accentColor: AppColors.navyPrimary,
                subtitle: 'Add / Edit / Roles',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FamilyMembersScreen(),
                  ),
                ),
              ),
              SummaryKpiCard(
                title: 'Settlements',
                value: CurrencyFormatter.formatPaise(ws.pendingSettlementsPaise),
                icon: Icons.handshake_rounded,
                accentColor: AppColors.warning,
                subtitle: 'Confirm & Manage',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SettlementsScreen(),
                  ),
                ),
              ),
              SummaryKpiCard(
                title: 'Categories',
                value: '${ws.categories.length} Total',
                icon: Icons.category_rounded,
                accentColor: AppColors.tealPrimary,
                subtitle: 'Add Custom Category',
                onTap: () => _showAddCategoryDialog(context, ref),
              ),
              SummaryKpiCard(
                title: 'Reports Export',
                value: 'PDF & Excel',
                icon: Icons.assessment_rounded,
                accentColor: AppColors.info,
                subtitle: 'Generate Reports',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReportsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Member Contributions Summary
          Text(
            'Individual Contributions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          ...ws.memberBalances.map(
            (b) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: MemberAvatar(
                  name: b.member.displayName,
                  hexColor: b.member.avatarColorHex,
                ),
                title: Text(
                  '${b.member.displayName} (${b.member.role.label})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Paid ${CurrencyFormatter.formatPaise(b.totalPaidPaise)} â€¢ Share ${CurrencyFormatter.formatPaise(b.totalSharePaise)}',
                ),
                trailing: Text(
                  CurrencyFormatter.formatPaise(
                    b.netBalancePaise,
                    showPlusSign: true,
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: b.netBalancePaise >= 0
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Expense Categories Management
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Expense Categories',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              TextButton.icon(
                onPressed: () => _showAddCategoryDialog(context, ref),
                icon: const Icon(Icons.add_rounded),
                label: const Text('New Category'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...ws.categories.map(
            (c) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: c.color.withValues(alpha: 0.14),
                  child: Icon(c.icon, color: c.color),
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(c.isDefault ? 'Default category' : 'Custom category'),
                trailing: c.isDefault
                    ? null
                    : IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                        onPressed: () => ref
                            .read(familyWorkspaceProvider.notifier)
                            .deleteCategory(c.id),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
