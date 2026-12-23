import 'dart:math';

import '../../models/expense_model.dart';
import '../../models/expense_split_model.dart';
import '../../models/family_member_model.dart';
import '../../models/report_models.dart';
import '../../models/settlement_model.dart';

class SettlementCalculator {
  SettlementCalculator._();

  /// Computes per-member paid, share, settlement adjustments, and net balances.
  static List<MemberBalance> calculateMemberBalances({
    required List<FamilyMember> members,
    required List<Expense> expenses,
    required List<ExpenseSplit> splits,
    required List<Settlement> settlements,
  }) {
    final paidByMember = <String, int>{};
    final shareByMember = <String, int>{};
    final settledPaidByMember = <String, int>{};
    final settledReceivedByMember = <String, int>{};
    final pendingOutgoing = <String, int>{};
    final pendingIncoming = <String, int>{};

    for (final m in members) {
      paidByMember[m.id] = 0;
      shareByMember[m.id] = 0;
      settledPaidByMember[m.id] = 0;
      settledReceivedByMember[m.id] = 0;
      pendingOutgoing[m.id] = 0;
      pendingIncoming[m.id] = 0;
    }

    for (final e in expenses) {
      paidByMember[e.paidByMemberId] =
          (paidByMember[e.paidByMemberId] ?? 0) + e.amountPaise;
    }

    for (final s in splits) {
      shareByMember[s.memberId] =
          (shareByMember[s.memberId] ?? 0) + s.amountPaise;
    }

    for (final st in settlements) {
      if (st.status == SettlementStatus.confirmed) {
        settledPaidByMember[st.fromMemberId] =
            (settledPaidByMember[st.fromMemberId] ?? 0) + st.amountPaise;
        settledReceivedByMember[st.toMemberId] =
            (settledReceivedByMember[st.toMemberId] ?? 0) + st.amountPaise;
      } else {
        // Pending or Paid awaiting confirmation
        pendingOutgoing[st.fromMemberId] =
            (pendingOutgoing[st.fromMemberId] ?? 0) + st.amountPaise;
        pendingIncoming[st.toMemberId] =
            (pendingIncoming[st.toMemberId] ?? 0) + st.amountPaise;
      }
    }

    final balances = members.map((m) {
      return MemberBalance(
        member: m,
        totalPaidPaise: paidByMember[m.id] ?? 0,
        totalSharePaise: shareByMember[m.id] ?? 0,
        settlementsPaidPaise: settledPaidByMember[m.id] ?? 0,
        settlementsReceivedPaise: settledReceivedByMember[m.id] ?? 0,
        pendingOutgoingPaise: pendingOutgoing[m.id] ?? 0,
        pendingIncomingPaise: pendingIncoming[m.id] ?? 0,
      );
    }).toList();

    balances.sort((a, b) => b.netBalancePaise.compareTo(a.netBalancePaise));
    return balances;
  }

  /// Simplifies balances into minimal "who owes whom" transfers in exact paise.
  static List<DebtTransfer> simplifyDebts(List<MemberBalance> balances) {
    final creditors = <({FamilyMember member, int amount})>[];
    final debtors = <({FamilyMember member, int amount})>[];

    for (final b in balances) {
      if (b.netBalancePaise > 0) {
        creditors.add((member: b.member, amount: b.netBalancePaise));
      } else if (b.netBalancePaise < 0) {
        debtors.add((member: b.member, amount: -b.netBalancePaise));
      }
    }

    creditors.sort((a, b) => b.amount.compareTo(a.amount));
    debtors.sort((a, b) => b.amount.compareTo(a.amount));

    final transfers = <DebtTransfer>[];
    int i = 0;
    int j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final transferAmount = min(debtor.amount, creditor.amount);

      if (transferAmount > 0) {
        transfers.add(
          DebtTransfer(
            fromMember: debtor.member,
            toMember: creditor.member,
            amountPaise: transferAmount,
          ),
        );
      }

      final remDebtor = debtor.amount - transferAmount;
      final remCreditor = creditor.amount - transferAmount;

      if (remDebtor == 0) {
        i++;
      } else {
        debtors[i] = (member: debtor.member, amount: remDebtor);
      }

      if (remCreditor == 0) {
        j++;
      } else {
        creditors[j] = (member: creditor.member, amount: remCreditor);
      }
    }

    return transfers;
  }

  /// Total unsettled amount (sum of all suggested transfers + pending settlements).
  static int totalOutstandingPaise(List<DebtTransfer> transfers) {
    return transfers.fold<int>(0, (sum, t) => sum + t.amountPaise);
  }
}
