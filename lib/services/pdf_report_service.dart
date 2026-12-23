import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/report_models.dart';
import 'file_export_io.dart'
    if (dart.library.js_interop) 'file_export_web.dart' as export_impl;

class PdfReportService {
  PdfReportService._();

  static Future<pw.ThemeData> _loadTheme() async {
    final regularData =
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
    final regular = pw.Font.ttf(regularData);
    final bold = pw.Font.ttf(boldData);
    return pw.ThemeData.withFont(
      base: regular,
      bold: bold,
    );
  }

  static Future<Uint8List> buildPdfBytes({
    required String familyName,
    required ExpenseReportData report,
  }) async {
    final theme = await _loadTheme();
    final pdf = pw.Document(theme: theme);
    const navy = PdfColor.fromInt(0xFF0F2744);
    const teal = PdfColor.fromInt(0xFF0D9488);
    const surface = PdfColor.fromInt(0xFFF4F7FA);
    const border = PdfColor.fromInt(0xFFE2E8F0);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 10),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: border, width: 1)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    familyName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  pw.Text(
                    '${report.title} • ${report.subtitle}',
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Currency: INR (₹)',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: teal,
                    ),
                  ),
                  pw.Text(
                    'Generated: ${DateFormatter.formatDateTime(DateTime.now())}',
                    style: const pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Family Expense • Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 12),
          // Summary banner
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: navy,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _kpiBox(
                  'Total Expenses',
                  CurrencyFormatter.formatPaise(report.totalPaise),
                ),
                _kpiBox(
                  'Transactions',
                  '${report.expenses.length}',
                ),
                _kpiBox(
                  'Top Category',
                  report.categoryBreakdown.isNotEmpty
                      ? report.categoryBreakdown.first.category.name
                      : 'N/A',
                ),
                _kpiBox(
                  'Members',
                  '${report.memberBalances.length}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // Category Breakdown
          if (report.categoryBreakdown.isNotEmpty) ...[
            pw.Text(
              'Category Breakdown',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 9.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: teal),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              headers: ['Category', 'Count', 'Amount (INR)', 'Share %'],
              data: report.categoryBreakdown
                  .map(
                    (c) => [
                      c.category.name,
                      '${c.expenseCount}',
                      CurrencyFormatter.formatPaise(c.totalPaise),
                      '${c.percentage.toStringAsFixed(1)}%',
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 18),
          ],

          // Member Balances
          if (report.memberBalances.isNotEmpty) ...[
            pw.Text(
              'Member Contributions & Balances',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 9.5,
              ),
              headerDecoration: const pw.BoxDecoration(color: navy),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              headers: ['Member', 'Role', 'Paid', 'Share', 'Net Balance'],
              data: report.memberBalances
                  .map(
                    (b) => [
                      b.member.displayName,
                      b.member.role.label,
                      CurrencyFormatter.formatPaise(b.totalPaidPaise),
                      CurrencyFormatter.formatPaise(b.totalSharePaise),
                      CurrencyFormatter.formatPaise(
                        b.netBalancePaise,
                        showPlusSign: true,
                      ),
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 18),
          ],

          // Who Owes Whom
          if (report.suggestedSettlements.isNotEmpty) ...[
            pw.Text(
              'Pending Settlements (Who Owes Whom)',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: surface,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: border),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: report.suggestedSettlements
                    .map(
                      (t) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              '${t.fromMember.displayName}  ->  ${t.toMember.displayName}',
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                            pw.Text(
                              CurrencyFormatter.formatPaise(t.amountPaise),
                              style: pw.TextStyle(
                                fontSize: 9.5,
                                fontWeight: pw.FontWeight.bold,
                                color: navy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            pw.SizedBox(height: 18),
          ],

          // Itemized Expenses
          pw.Text(
            'Expense Transactions',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          pw.SizedBox(height: 6),
          if (report.expenses.isEmpty)
            pw.Text(
              'No expenses recorded for this period.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 9,
              ),
              headerDecoration: const pw.BoxDecoration(color: navy),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellPadding:
                  const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              headers: [
                'Date',
                'Time',
                'Title',
                'Category',
                'Paid By',
                'Split',
                'Amount (₹)',
              ],
              data: report.expenses.map((e) {
                final catName =
                    report.categoryMap[e.categoryId]?.name ?? 'Other';
                final payerName =
                    report.memberMap[e.paidByMemberId]?.displayName ?? 'Member';
                return [
                  DateFormatter.formatDate(e.expenseDate),
                  DateFormatter.formatTime(e.expenseDate),
                  e.title,
                  catName,
                  payerName,
                  e.splitType.label,
                  CurrencyFormatter.formatPaise(e.amountPaise),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _kpiBox(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(
            fontSize: 8.5,
            color: PdfColors.grey300,
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
        ),
      ],
    );
  }

  static Future<String> saveAndSharePdf({
    required String familyName,
    required ExpenseReportData report,
  }) async {
    final bytes = await buildPdfBytes(familyName: familyName, report: report);
    final safeTitle = report.periodType.name;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'family_expense_${safeTitle}_$timestamp.pdf';
    return export_impl.saveAndShareBytesImpl(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
      subject: '$familyName - ${report.title}',
      text:
          '${report.title} (${report.subtitle}) - Total: ${CurrencyFormatter.formatPaise(report.totalPaise)}',
    );
  }

  static Future<void> previewPdf({
    required String familyName,
    required ExpenseReportData report,
  }) async {
    final bytes = await buildPdfBytes(familyName: familyName, report: report);
    await Printing.layoutPdf(
      name: '${familyName}_${report.title}',
      onLayout: (_) async => bytes,
    );
  }
}
