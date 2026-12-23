import 'dart:typed_data';
import 'package:excel/excel.dart';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/report_models.dart';
import 'file_export_io.dart'
    if (dart.library.js_interop) 'file_export_web.dart' as export_impl;

class ExcelReportService {
  ExcelReportService._();

  static Uint8List buildExcelBytes({
    required String familyName,
    required ExpenseReportData report,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    // 1. Summary Sheet
    final summarySheet = excel['Summary'];
    summarySheet.appendRow([
      TextCellValue('Family Expense Sharing Report'),
    ]);
    summarySheet.appendRow([
      TextCellValue('Family Name'),
      TextCellValue(familyName),
    ]);
    summarySheet.appendRow([
      TextCellValue('Report Type'),
      TextCellValue(report.title),
    ]);
    summarySheet.appendRow([
      TextCellValue('Period'),
      TextCellValue(report.subtitle),
    ]);
    summarySheet.appendRow([
      TextCellValue('Currency'),
      TextCellValue('INR (₹)'),
    ]);
    summarySheet.appendRow([
      TextCellValue('Total Expenses'),
      TextCellValue(CurrencyFormatter.formatPaise(report.totalPaise)),
    ]);
    summarySheet.appendRow([
      TextCellValue('Total Transactions'),
      IntCellValue(report.expenses.length),
    ]);
    summarySheet.appendRow([
      TextCellValue('Generated At'),
      TextCellValue(DateFormatter.formatDateTime(DateTime.now())),
    ]);

    // 2. Expenses Sheet
    final expSheet = excel['Expenses'];
    expSheet.appendRow([
      TextCellValue('Date (DD/MM/YYYY)'),
      TextCellValue('Time (12h)'),
      TextCellValue('Title'),
      TextCellValue('Category'),
      TextCellValue('Paid By'),
      TextCellValue('Split Type'),
      TextCellValue('Amount (INR)'),
      TextCellValue('Formatted (₹)'),
      TextCellValue('Description'),
    ]);

    for (final e in report.expenses) {
      final catName = report.categoryMap[e.categoryId]?.name ?? 'Other';
      final payerName =
          report.memberMap[e.paidByMemberId]?.displayName ?? 'Member';
      expSheet.appendRow([
        TextCellValue(DateFormatter.formatDate(e.expenseDate)),
        TextCellValue(DateFormatter.formatTime(e.expenseDate)),
        TextCellValue(e.title),
        TextCellValue(catName),
        TextCellValue(payerName),
        TextCellValue(e.splitType.label),
        DoubleCellValue(e.amountRupees),
        TextCellValue(CurrencyFormatter.formatPaise(e.amountPaise)),
        TextCellValue(e.description ?? ''),
      ]);
    }

    // 3. Member Balances Sheet
    final memberSheet = excel['Member Balances'];
    memberSheet.appendRow([
      TextCellValue('Member'),
      TextCellValue('Role'),
      TextCellValue('Paid (₹)'),
      TextCellValue('Share (₹)'),
      TextCellValue('Settled Paid (₹)'),
      TextCellValue('Settled Received (₹)'),
      TextCellValue('Net Balance (₹)'),
    ]);
    for (final b in report.memberBalances) {
      memberSheet.appendRow([
        TextCellValue(b.member.displayName),
        TextCellValue(b.member.role.label),
        TextCellValue(CurrencyFormatter.formatPaise(b.totalPaidPaise)),
        TextCellValue(CurrencyFormatter.formatPaise(b.totalSharePaise)),
        TextCellValue(CurrencyFormatter.formatPaise(b.settlementsPaidPaise)),
        TextCellValue(
            CurrencyFormatter.formatPaise(b.settlementsReceivedPaise)),
        TextCellValue(
          CurrencyFormatter.formatPaise(b.netBalancePaise, showPlusSign: true),
        ),
      ]);
    }

    // 4. Category Breakdown Sheet
    final catSheet = excel['Category Breakdown'];
    catSheet.appendRow([
      TextCellValue('Category'),
      TextCellValue('Transactions'),
      TextCellValue('Amount (₹)'),
      TextCellValue('Percentage'),
    ]);
    for (final c in report.categoryBreakdown) {
      catSheet.appendRow([
        TextCellValue(c.category.name),
        IntCellValue(c.expenseCount),
        TextCellValue(CurrencyFormatter.formatPaise(c.totalPaise)),
        TextCellValue('${c.percentage.toStringAsFixed(1)}%'),
      ]);
    }

    // 5. Who Owes Whom Sheet
    final settleSheet = excel['Settlements'];
    settleSheet.appendRow([
      TextCellValue('From Member'),
      TextCellValue('To Member'),
      TextCellValue('Amount (₹)'),
    ]);
    for (final t in report.suggestedSettlements) {
      settleSheet.appendRow([
        TextCellValue(t.fromMember.displayName),
        TextCellValue(t.toMember.displayName),
        TextCellValue(CurrencyFormatter.formatPaise(t.amountPaise)),
      ]);
    }

    if (defaultSheet != null && defaultSheet != 'Summary') {
      excel.delete(defaultSheet);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static Future<String> saveAndShareExcel({
    required String familyName,
    required ExpenseReportData report,
  }) async {
    final bytes = buildExcelBytes(familyName: familyName, report: report);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'family_expense_${report.periodType.name}_$timestamp.xlsx';
    return export_impl.saveAndShareBytesImpl(
      bytes: bytes,
      fileName: fileName,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      subject: '$familyName - ${report.title} (Excel)',
      text: '${report.title} (${report.subtitle}) Excel export in INR.',
    );
  }
}
