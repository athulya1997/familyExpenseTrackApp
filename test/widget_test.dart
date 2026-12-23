import 'package:flutter_test/flutter_test.dart';

import 'package:family_expense/core/constants/default_categories.dart';
import 'package:family_expense/core/utils/currency_formatter.dart';
import 'package:family_expense/core/utils/date_formatter.dart';
import 'package:family_expense/core/utils/report_builder.dart';
import 'package:family_expense/core/utils/settlement_calculator.dart';
import 'package:family_expense/core/utils/split_calculator.dart';
import 'package:family_expense/models/expense_model.dart';
import 'package:family_expense/models/family_member_model.dart';
import 'package:family_expense/models/report_models.dart';
import 'package:family_expense/models/settlement_model.dart';
import 'package:family_expense/services/excel_report_service.dart';

void main() {
  group('CurrencyFormatter (INR)', () {
    test('formats Indian numbering system accurately', () {
      expect(CurrencyFormatter.formatRupees(150000), '₹1,50,000.00');
      expect(CurrencyFormatter.formatRupees(4000), '₹4,000.00');
      expect(CurrencyFormatter.formatRupees(1000), '₹1,000.00');
      expect(CurrencyFormatter.formatRupees(500), '₹500.00');
      expect(CurrencyFormatter.formatRupees(12345678.9), '₹1,23,45,678.90');
      expect(
        CurrencyFormatter.formatPaise(-100000),
        '-₹1,000.00',
      );
      expect(
        CurrencyFormatter.formatPaise(100000, showPlusSign: true),
        '+₹1,000.00',
      );
    });
  });

  group('DateFormatter', () {
    test('formats DD/MM/YYYY and 12-hour time', () {
      final dt = DateTime(2026, 12, 15, 14, 35);
      expect(DateFormatter.formatDate(dt), '15/12/2026');
      expect(DateFormatter.formatTime(dt), '02:35 PM');
      expect(DateFormatter.formatDateTime(dt), '15/12/2026, 02:35 PM');
    });
  });

  group('SplitCalculator', () {
    test('splits ₹4,000 equally among 4 members to exact ₹1,000 each', () {
      final splits = SplitCalculator.calculatePaiseSplits(
        totalPaise: 400000,
        splitType: SplitType.equal,
        memberIds: ['father', 'mother', 'son', 'daughter'],
      );
      expect(splits['father'], 100000);
      expect(splits['mother'], 100000);
      expect(splits['son'], 100000);
      expect(splits['daughter'], 100000);
      expect(splits.values.reduce((a, b) => a + b), 400000);
    });

    test('handles odd paise remainder cleanly without drift', () {
      final splits = SplitCalculator.calculatePaiseSplits(
        totalPaise: 10000, // ₹100.00
        splitType: SplitType.equal,
        memberIds: ['a', 'b', 'c'],
      );
      expect(splits['a'], 3334);
      expect(splits['b'], 3333);
      expect(splits['c'], 3333);
      expect(splits.values.reduce((a, b) => a + b), 10000);
    });

    test('handles percentage split with largest-remainder rounding', () {
      final splits = SplitCalculator.calculatePaiseSplits(
        totalPaise: 10000, // ₹100.00
        splitType: SplitType.percentage,
        memberIds: ['a', 'b', 'c'],
        percentages: {'a': 33.33, 'b': 33.33, 'c': 33.34},
      );
      expect(splits.values.reduce((a, b) => a + b), 10000);
    });

    test('rejects invalid custom split totals', () {
      expect(
        () => SplitCalculator.calculatePaiseSplits(
          totalPaise: 400000,
          splitType: SplitType.custom,
          memberIds: ['a', 'b'],
          customAmountsPaise: {'a': 200000, 'b': 150000},
        ),
        throwsA(isA<SplitCalculationException>()),
      );
    });
  });

  group('SettlementCalculator', () {
    final now = DateTime(2026, 12, 15, 10, 0);
    final members = [
      FamilyMember(
        id: 'father',
        familyId: 'fam1',
        displayName: 'Father',
        role: MemberRole.admin,
        joinedAt: now,
      ),
      FamilyMember(
        id: 'mother',
        familyId: 'fam1',
        displayName: 'Mother',
        role: MemberRole.member,
        joinedAt: now,
      ),
      FamilyMember(
        id: 'son',
        familyId: 'fam1',
        displayName: 'Son',
        role: MemberRole.member,
        joinedAt: now,
      ),
      FamilyMember(
        id: 'daughter',
        familyId: 'fam1',
        displayName: 'Daughter',
        role: MemberRole.member,
        joinedAt: now,
      ),
    ];

    test('computes Father ₹4,000 scenario and confirmed settlement', () {
      final expense = Expense(
        id: 'exp1',
        familyId: 'fam1',
        title: 'Groceries',
        amountPaise: 400000,
        categoryId: 'cat_groceries',
        paidByMemberId: 'father',
        splitType: SplitType.equal,
        expenseDate: now,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      );

      final splits = SplitCalculator.buildSplitModels(
        expenseId: 'exp1',
        familyId: 'fam1',
        totalPaise: 400000,
        splitType: SplitType.equal,
        memberIds: members.map((m) => m.id).toList(),
        idGenerator: () => DateTime.now().microsecondsSinceEpoch.toString(),
      );

      final balancesBefore = SettlementCalculator.calculateMemberBalances(
        members: members,
        expenses: [expense],
        splits: splits,
        settlements: const [],
      );

      final fatherBefore =
          balancesBefore.firstWhere((b) => b.member.id == 'father');
      expect(fatherBefore.totalPaidPaise, 400000);
      expect(fatherBefore.totalSharePaise, 100000);
      expect(fatherBefore.netBalancePaise, 300000);

      final transfersBefore =
          SettlementCalculator.simplifyDebts(balancesBefore);
      expect(transfersBefore.length, 3);
      for (final t in transfersBefore) {
        expect(t.toMember.id, 'father');
        expect(t.amountPaise, 100000);
      }

      // Now Mother pays ₹1,000 and Father confirms
      final confirmed = Settlement(
        id: 'stl1',
        familyId: 'fam1',
        fromMemberId: 'mother',
        toMemberId: 'father',
        amountPaise: 100000,
        status: SettlementStatus.confirmed,
        createdAt: now,
        paidAt: now,
        confirmedAt: now,
        confirmedBy: 'u1',
      );

      final balancesAfter = SettlementCalculator.calculateMemberBalances(
        members: members,
        expenses: [expense],
        splits: splits,
        settlements: [confirmed],
      );

      final motherAfter =
          balancesAfter.firstWhere((b) => b.member.id == 'mother');
      final fatherAfter =
          balancesAfter.firstWhere((b) => b.member.id == 'father');
      expect(motherAfter.netBalancePaise, 0);
      expect(fatherAfter.netBalancePaise, 200000);

      final transfersAfter = SettlementCalculator.simplifyDebts(balancesAfter);
      expect(transfersAfter.length, 2);
    });

    test('generates Excel workbook and default 13 categories', () {
      final cats = DefaultCategories.buildForFamily(
        familyId: 'fam1',
        createdBy: 'u1',
        deterministicIds: true,
      );
      expect(cats.length, 13);

      final report = ReportBuilder.build(
        periodType: ReportPeriodType.monthly,
        anchorDate: now,
        allExpenses: const [],
        allSplits: const [],
        members: members,
        categories: cats,
        settlements: const [],
      );
      final bytes = ExcelReportService.buildExcelBytes(
        familyName: 'Sharma Family',
        report: report,
      );
      expect(bytes, isNotEmpty);
    });
  });
}
