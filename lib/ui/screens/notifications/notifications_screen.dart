import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/notification_model.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.newExpense:
        return Icons.receipt_long_rounded;
      case NotificationType.expenseUpdated:
        return Icons.edit_note_rounded;
      case NotificationType.settlementReminder:
        return Icons.handshake_rounded;
      case NotificationType.memberJoined:
        return Icons.person_add_alt_1_rounded;
      case NotificationType.monthlySummary:
        return Icons.analytics_rounded;
    }
  }

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.newExpense:
        return AppColors.tealPrimary;
      case NotificationType.expenseUpdated:
        return AppColors.info;
      case NotificationType.settlementReminder:
        return AppColors.warning;
      case NotificationType.memberJoined:
        return AppColors.success;
      case NotificationType.monthlySummary:
        return AppColors.navyPrimary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(familyWorkspaceProvider);
    final items = ws.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (ws.unreadNotificationCount > 0)
            TextButton(
              onPressed: () => ref
                  .read(familyWorkspaceProvider.notifier)
                  .markAllNotificationsRead(),
              child: const Text('Mark All Read'),
            ),
        ],
      ),
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: Icons.notifications_none_rounded,
                  title: 'No notifications yet',
                  subtitle:
                      'Expense updates, new members, and settlement reminders appear here.',
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, idx) {
                final n = items[idx];
                final color = _colorForType(n.type);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: n.isRead
                      ? null
                      : AppColors.tealPrimary.withValues(alpha: 0.06),
                  child: ListTile(
                    onTap: () {
                      if (!n.isRead) {
                        ref
                            .read(familyWorkspaceProvider.notifier)
                            .markNotificationRead(n.id);
                      }
                    },
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.14),
                      child: Icon(_iconForType(n.type), color: color),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w600 : FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.tealPrimary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(n.body),
                        const SizedBox(height: 4),
                        Text(
                          '${n.type.label} â€¢ ${DateFormatter.formatDateTime(n.createdAt)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
