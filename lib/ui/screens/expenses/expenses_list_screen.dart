import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import 'add_edit_expense_screen.dart';
import 'expense_detail_screen.dart';

class ExpensesListScreen extends ConsumerStatefulWidget {
  const ExpensesListScreen({super.key});

  @override
  ConsumerState<ExpensesListScreen> createState() => _ExpensesListScreenState();
}

class _ExpensesListScreenState extends ConsumerState<ExpensesListScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  DateTimeRange? _dateRange;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(familyWorkspaceProvider);
    final filtered = ws.expenses.where((e) {
      if (_selectedCategoryId != null && e.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_dateRange != null) {
        final start = DateTime(
          _dateRange!.start.year,
          _dateRange!.start.month,
          _dateRange!.start.day,
        );
        final end = DateTime(
          _dateRange!.end.year,
          _dateRange!.end.month,
          _dateRange!.end.day,
          23,
          59,
          59,
        );
        if (e.expenseDate.isBefore(start) || e.expenseDate.isAfter(end)) {
          return false;
        }
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        final catName = (ws.categoryMap[e.categoryId]?.name ?? '').toLowerCase();
        final payerName =
            (ws.memberMap[e.paidByMemberId]?.displayName ?? '').toLowerCase();
        final match = e.title.toLowerCase().contains(q) ||
            (e.description ?? '').toLowerCase().contains(q) ||
            catName.contains(q) ||
            payerName.contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    final filteredTotalPaise =
        filtered.fold<int>(0, (sum, e) => sum + e.amountPaise);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Expenses'),
        actions: [
          IconButton(
            tooltip: 'Filter by Date',
            onPressed: _pickDateRange,
            icon: Icon(
              Icons.date_range_rounded,
              color: _dateRange != null ? AppColors.tealPrimary : null,
            ),
          ),
          if (_selectedCategoryId != null ||
              _dateRange != null ||
              _query.isNotEmpty)
            IconButton(
              tooltip: 'Clear Filters',
              onPressed: () {
                setState(() {
                  _searchCtrl.clear();
                  _query = '';
                  _selectedCategoryId = null;
                  _dateRange = null;
                });
              },
              icon: const Icon(Icons.filter_alt_off_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search title, member, category...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: _selectedCategoryId == null,
                    label: const Text('All Categories'),
                    onSelected: (_) =>
                        setState(() => _selectedCategoryId = null),
                  ),
                ),
                ...ws.categories.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: _selectedCategoryId == c.id,
                      avatar: Icon(c.icon, size: 16, color: c.color),
                      label: Text(c.name),
                      onSelected: (_) => setState(() {
                        _selectedCategoryId =
                            _selectedCategoryId == c.id ? null : c.id;
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_dateRange != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Chip(
                    label: Text(
                      '${DateFormatter.formatDate(_dateRange!.start)} - ${DateFormatter.formatDate(_dateRange!.end)}',
                    ),
                    onDeleted: () => setState(() => _dateRange = null),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filtered.length} transaction${filtered.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  'Total: ${CurrencyFormatter.formatPaise(filteredTotalPaise)}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.tealPrimary,
                      ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateCard(
                        icon: Icons.receipt_long_rounded,
                        title: 'No matching expenses',
                        subtitle:
                            'Try clearing filters or add a new family expense.',
                        action: FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AddEditExpenseScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Expense'),
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () =>
                        ref.read(familyWorkspaceProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final exp = filtered[index];
                        return ExpenseListTile(
                          expense: exp,
                          category: ws.categoryMap[exp.categoryId],
                          paidBy: ws.memberMap[exp.paidByMemberId],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ExpenseDetailScreen(expenseId: exp.id),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
