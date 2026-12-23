import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../models/family_member_model.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class FamilyMembersScreen extends ConsumerWidget {
  const FamilyMembersScreen({super.key});

  Future<void> _showAddOrEditMemberDialog(
    BuildContext context,
    WidgetRef ref, {
    FamilyMember? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.displayName ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final relCtrl =
        TextEditingController(text: existing?.relationLabel ?? '');
    MemberRole role = existing?.role ?? MemberRole.member;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Family Member' : 'Edit Member'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: relCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Relation (e.g. Father, Mother, Son)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (Optional)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MemberRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: MemberRole.values
                      .map(
                        (r) => DropdownMenuItem(value: r, child: Text(r.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => role = v);
                  },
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
                try {
                  if (existing == null) {
                    await ref.read(familyWorkspaceProvider.notifier).addMember(
                          displayName: nameCtrl.text,
                          email: emailCtrl.text,
                          relationLabel: relCtrl.text,
                          role: role,
                        );
                  } else {
                    await ref
                        .read(familyWorkspaceProvider.notifier)
                        .updateMember(
                          existing.copyWith(
                            displayName: nameCtrl.text.trim(),
                            email: emailCtrl.text.trim().isEmpty
                                ? null
                                : emailCtrl.text.trim(),
                            relationLabel: relCtrl.text.trim().isEmpty
                                ? null
                                : relCtrl.text.trim(),
                            role: role,
                          ),
                        );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString())),
                    );
                  }
                }
              },
              child: Text(existing == null ? 'Add Member' : 'Save'),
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
    final family = ws.activeFamily;
    final isAdmin = ws.isUserAdmin(user?.id);
    final balanceMap = {for (final b in ws.memberBalances) b.member.id: b};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Members'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Add Member',
              onPressed: () => _showAddOrEditMemberDialog(context, ref),
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (family != null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navyPrimary, AppColors.navyLight],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Shareable Invitation Code',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          family.inviteCode,
                          style: const TextStyle(
                            color: AppColors.tealAccent,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy Code',
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: family.inviteCode),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Invite code copied to clipboard'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, color: Colors.white),
                      ),
                      IconButton(
                        tooltip: 'Share Invite Code',
                        onPressed: () {
                          SharePlus.instance.share(
                            ShareParams(
                              text:
                                  'Join "${family.name}" on Family Expense using invite code: ${family.inviteCode}',
                              subject: 'Join ${family.name}',
                            ),
                          );
                        },
                        icon:
                            const Icon(Icons.share_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          ...ws.members.map((m) {
            final bal = balanceMap[m.id];
            final paid = bal?.totalPaidPaise ?? 0;
            final share = bal?.totalSharePaise ?? 0;
            final net = bal?.netBalancePaise ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        MemberAvatar(
                          name: m.displayName,
                          hexColor: m.avatarColorHex,
                          radius: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      m.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: m.isAdmin
                                          ? AppColors.navyPrimary
                                              .withValues(alpha: 0.12)
                                          : AppColors.tealPrimary
                                              .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      m.role.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: m.isAdmin
                                            ? AppColors.navyPrimary
                                            : AppColors.tealPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (m.relationLabel != null) m.relationLabel!,
                                  if (m.email != null) m.email!,
                                ].join(' â€¢ '),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (isAdmin)
                          PopupMenuButton<String>(
                            onSelected: (value) async {
                              if (value == 'edit') {
                                await _showAddOrEditMemberDialog(
                                  context,
                                  ref,
                                  existing: m,
                                );
                              } else if (value == 'remove') {
                                try {
                                  await ref
                                      .read(familyWorkspaceProvider.notifier)
                                      .removeMember(m.id);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit / Change Role'),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Text('Remove Member'),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ContribStat(
                          label: 'Paid',
                          value: CurrencyFormatter.formatPaise(paid),
                        ),
                        _ContribStat(
                          label: 'Share',
                          value: CurrencyFormatter.formatPaise(share),
                        ),
                        _ContribStat(
                          label: 'Net Balance',
                          value: CurrencyFormatter.formatPaise(
                            net,
                            showPlusSign: true,
                          ),
                          color: net >= 0 ? AppColors.success : AppColors.error,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ContribStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _ContribStat({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: color,
          ),
        ),
      ],
    );
  }
}
