import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/report_models.dart';
import '../../../models/settlement_model.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class SettlementsScreen extends ConsumerWidget {
  const SettlementsScreen({super.key});

  Future<void> _showSettleDialog(
    BuildContext context,
    WidgetRef ref,
    DebtTransfer transfer,
  ) async {
    final amountCtrl = TextEditingController(
      text: (transfer.amountPaise / 100.0).toStringAsFixed(2),
    );
    final noteCtrl = TextEditingController();
    String method = 'UPI';
    bool markConfirmedImmediately = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Record Settlement',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                '${transfer.fromMember.displayName} paying ${transfer.toMember.displayName}',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (â‚¹)',
                  prefixText: 'â‚¹ ',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: const [
                  DropdownMenuItem(value: 'UPI', child: Text('UPI / GPay / PhonePe')),
                  DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer (NEFT/IMPS)')),
                  DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                ],
                onChanged: (v) => setModalState(() => method = v ?? 'UPI'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reference / Note (Optional)',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Confirm receipt immediately'),
                subtitle: const Text(
                  'Turn off if recipient needs to confirm later',
                ),
                value: markConfirmedImmediately,
                onChanged: (v) =>
                    setModalState(() => markConfirmedImmediately = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final paise =
                      CurrencyFormatter.tryParseToPaise(amountCtrl.text);
                  if (paise == null || paise <= 0) return;
                  await ref
                      .read(familyWorkspaceProvider.notifier)
                      .recordSettlement(
                        fromMemberId: transfer.fromMember.id,
                        toMemberId: transfer.toMember.id,
                        amountPaise: paise,
                        status: markConfirmedImmediately
                            ? SettlementStatus.confirmed
                            : SettlementStatus.paid,
                        paymentMethod: method,
                        note: noteCtrl.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  markConfirmedImmediately
                      ? 'Mark as Paid & Confirm'
                      : 'Mark as Paid (Pending Confirmation)',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(familyWorkspaceProvider);
    final balances = ws.memberBalances;
    final transfers = ws.suggestedSettlements;
    final settlements = ws.settlements;
    final pendingRecords =
        settlements.where((s) => s.status != SettlementStatus.confirmed).toList();
    final completedRecords =
        settlements.where((s) => s.status == SettlementStatus.confirmed).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Settlements & Balances')),
      body: RefreshIndicator(
        onRefresh: () => ref.read(familyWorkspaceProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Who Owes Whom
            Text(
              'Who Owes Whom',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            if (transfers.isEmpty)
              const EmptyStateCard(
                icon: Icons.verified_rounded,
                title: 'All Settled Up!',
                subtitle: 'No outstanding balances between family members.',
              )
            else
              ...transfers.map(
                (t) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            MemberAvatar(
                              name: t.fromMember.displayName,
                              hexColor: t.fromMember.avatarColorHex,
                              radius: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  children: [
                                    TextSpan(
                                      text: t.fromMember.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const TextSpan(text: ' owes '),
                                    TextSpan(
                                      text: t.toMember.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatPaise(t.amountPaise),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await ref
                                      .read(familyWorkspaceProvider.notifier)
                                      .sendSettlementReminder(t);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Reminder sent to ${t.fromMember.displayName}',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 16,
                                ),
                                label: const Text('Remind'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () =>
                                    _showSettleDialog(context, ref, t),
                                icon: const Icon(Icons.check_circle_outline,
                                    size: 16),
                                label: const Text('Mark Paid'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),

            // Individual Balances
            Text(
              'Individual Member Balances',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            ...balances.map((b) {
              final net = b.netBalancePaise;
              final isPositive = net > 0;
              final isZero = net == 0;
              final color = isZero
                  ? AppColors.tealPrimary
                  : (isPositive ? AppColors.success : AppColors.error);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      MemberAvatar(
                        name: b.member.displayName,
                        hexColor: b.member.avatarColorHex,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.member.displayName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Paid ${CurrencyFormatter.formatPaise(b.totalPaidPaise)} â€¢ Share ${CurrencyFormatter.formatPaise(b.totalSharePaise)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.formatPaise(
                              net,
                              showPlusSign: true,
                            ),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                          Text(
                            isZero
                                ? 'Settled'
                                : (isPositive ? 'Gets back' : 'Owes'),
                            style: TextStyle(
                              fontSize: 11,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 18),

            // Pending Confirmations
            if (pendingRecords.isNotEmpty) ...[
              Text(
                'Pending Payments & Confirmations',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              ...pendingRecords.map((s) {
                final from = ws.memberMap[s.fromMemberId];
                final to = ws.memberMap[s.toMemberId];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${from?.displayName ?? 'Member'} -> ${to?.displayName ?? 'Member'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.formatPaise(s.amountPaise),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${s.status.label} â€¢ ${s.paymentMethod ?? 'UPI'} â€¢ ${DateFormatter.formatDateTime(s.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (s.status == SettlementStatus.pending)
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => ref
                                      .read(familyWorkspaceProvider.notifier)
                                      .markSettlementPaid(s.id),
                                  child: const Text('Mark Paid'),
                                ),
                              ),
                            if (s.status == SettlementStatus.pending)
                              const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => ref
                                    .read(familyWorkspaceProvider.notifier)
                                    .confirmSettlement(s.id),
                                child: const Text('Confirm Settlement'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),
            ],

            // Settlement History
            Text(
              'Settlement History',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            if (completedRecords.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No confirmed settlements recorded yet.'),
                ),
              )
            else
              ...completedRecords.map((s) {
                final from = ws.memberMap[s.fromMemberId];
                final to = ws.memberMap[s.toMemberId];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.success,
                      child: Icon(Icons.check_rounded, color: Colors.white),
                    ),
                    title: Text(
                      '${from?.displayName ?? 'Member'} paid ${to?.displayName ?? 'Member'}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${s.paymentMethod ?? 'UPI'} â€¢ ${DateFormatter.formatDateTime(s.confirmedAt ?? s.createdAt)}',
                    ),
                    trailing: Text(
                      CurrencyFormatter.formatPaise(s.amountPaise),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
