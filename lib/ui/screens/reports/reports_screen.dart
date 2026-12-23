import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/report_builder.dart';
import '../../../models/report_models.dart';
import '../../../providers/app_providers.dart';
import '../../../services/excel_report_service.dart';
import '../../../services/pdf_report_service.dart';
import '../../widgets/charts/category_pie_chart.dart';
import '../../widgets/charts/expense_bar_chart.dart';
import '../../widgets/common_widgets.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriodType _periodType = ReportPeriodType.monthly;
  DateTime _anchorDate = DateTime.now();
  String? _selectedMemberId;
  String? _selectedCategoryId;
  bool _isExporting = false;

  Future<void> _pickAnchorDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _anchorDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _anchorDate = picked);
    }
  }

  Future<void> _exportPdf(String familyName, ExpenseReportData report) async {
    setState(() => _isExporting = true);
    try {
      final savedPath = await PdfReportService.saveAndSharePdf(
        familyName: familyName,
        report: report,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF exported: ${savedPath.split('/').last}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _previewPdf(String familyName, ExpenseReportData report) async {
    setState(() => _isExporting = true);
    try {
      await PdfReportService.previewPdf(
        familyName: familyName,
        report: report,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF preview error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportExcel(String familyName, ExpenseReportData report) async {
    setState(() => _isExporting = true);
    try {
      final savedPath = await ExcelReportService.saveAndShareExcel(
        familyName: familyName,
        report: report,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel exported: ${savedPath.split('/').last}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel export error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(familyWorkspaceProvider);
    final familyName = ws.activeFamily?.name ?? 'Family Expense';

    if (_selectedMemberId == null && ws.members.isNotEmpty) {
      _selectedMemberId = ws.members.first.id;
    }

    final report = ReportBuilder.build(
      periodType: _periodType,
      anchorDate: _anchorDate,
      allExpenses: ws.expenses,
      allSplits: ws.splits,
      members: ws.members,
      categories: ws.categories,
      settlements: ws.settlements,
      selectedMemberId: _selectedMemberId,
      selectedCategoryId: _selectedCategoryId,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Pick Date / Period',
            onPressed: _pickAnchorDate,
            icon: const Icon(Icons.calendar_month_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          // Report Type Selector
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ReportPeriodType.values.map((type) {
                final selected = _periodType == type;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    label: Text(type.label),
                    onSelected: (_) => setState(() => _periodType = type),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (_periodType == ReportPeriodType.member && ws.members.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedMemberId,
                decoration: const InputDecoration(labelText: 'Select Member'),
                items: ws.members
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text(m.displayName),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedMemberId = v),
              ),
            ),

          if (_periodType == ReportPeriodType.category &&
              ws.categories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String?>(
                initialValue: _selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Select Category'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('All Categories'),
                  ),
                  ...ws.categories.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text(c.name),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedCategoryId = v),
              ),
            ),

          // Summary Header Card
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            report.subtitle,
                            style: TextStyle(
                              color: AppColors.tealAccent,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _pickAnchorDate,
                      icon: const Icon(Icons.edit_calendar_rounded,
                          color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  CurrencyFormatter.formatPaise(report.totalPaise),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${report.expenses.length} transactions â€¢ ${DateFormatter.formatDate(report.startDate)} to ${DateFormatter.formatDate(report.endDate)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.tealPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: _isExporting
                            ? null
                            : () => _exportPdf(familyName, report),
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 17),
                        label: const Text('PDF'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: _isExporting
                            ? null
                            : () => _exportExcel(familyName, report),
                        icon: const Icon(Icons.table_chart_rounded, size: 17),
                        label: const Text('Excel'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                      ),
                      tooltip: 'Print / Preview PDF',
                      onPressed: _isExporting
                          ? null
                          : () => _previewPdf(familyName, report),
                      icon: const Icon(Icons.print_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Bar Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spending Distribution',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  ExpenseBarChart(
                    buckets: report.chartBuckets,
                    barColor: AppColors.navyLight,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Category Pie Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category-wise Share',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  CategoryPieChart(items: report.categoryBreakdown),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Category Breakdown List
          if (report.categoryBreakdown.isNotEmpty) ...[
            Text(
              'Category Totals',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            ...report.categoryBreakdown.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: c.category.color.withValues(alpha: 0.15),
                    child: Icon(c.category.icon, color: c.category.color),
                  ),
                  title: Text(
                    c.category.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${c.expenseCount} expense${c.expenseCount == 1 ? '' : 's'} â€¢ ${c.percentage.toStringAsFixed(1)}%',
                  ),
                  trailing: Text(
                    CurrencyFormatter.formatPaise(c.totalPaise),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Member Breakdown List
          Text(
            'Member Contributions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          ...report.memberBalances.map(
            (b) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: MemberAvatar(
                  name: b.member.displayName,
                  hexColor: b.member.avatarColorHex,
                ),
                title: Text(
                  b.member.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Paid: ${CurrencyFormatter.formatPaise(b.totalPaidPaise)} | Share: ${CurrencyFormatter.formatPaise(b.totalSharePaise)}',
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
        ],
      ),
    );
  }
}
