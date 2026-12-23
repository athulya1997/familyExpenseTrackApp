import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../family/admin_dashboard_screen.dart';
import '../family/family_members_screen.dart';
import '../family/family_setup_screen.dart';
import '../notifications/notifications_screen.dart';
import '../settlements/settlements_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _showEditProfileDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
    String? currentPhone,
  ) async {
    final nameCtrl = TextEditingController(text: currentName);
    final phoneCtrl = TextEditingController(text: currentPhone ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await ref.read(authControllerProvider.notifier).updateProfile(
                    fullName: nameCtrl.text,
                    phone: phoneCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final ws = ref.watch(familyWorkspaceProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final isAdmin = ws.isUserAdmin(user?.id);
    final isFirebase = ref.watch(repositoryProvider).isFirebaseBackend;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  MemberAvatar(
                    name: user?.fullName ?? 'User',
                    hexColor: '#0F2744',
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'User',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (user?.phone != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            user!.phone!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.tealPrimary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${ws.activeFamily?.name ?? 'No Family'} â€¢ ${isAdmin ? 'Admin' : 'Member'}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tealPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit Profile',
                    onPressed: user == null
                        ? null
                        : () => _showEditProfileDialog(
                              context,
                              ref,
                              user.fullName,
                              user.phone,
                            ),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Family Switcher
          if (ws.families.isNotEmpty) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Active Family Group',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const FamilySetupScreen(canPop: true),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('New / Join'),
                        ),
                      ],
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: ws.activeFamily?.id,
                      items: ws.families
                          .map(
                            (f) => DropdownMenuItem(
                              value: f.id,
                              child: Text('${f.name} (${f.inviteCode})'),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          ref
                              .read(familyWorkspaceProvider.notifier)
                              .switchFamily(val);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          Card(
            child: Column(
              children: [
                if (isAdmin) ...[
                  ListTile(
                    leading: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppColors.navyPrimary,
                    ),
                    title: const Text('Admin Dashboard'),
                    subtitle: const Text('Categories, roles & family audit'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AdminDashboardScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.groups_rounded),
                  title: const Text('Family Members & Invite Code'),
                  subtitle: Text('${ws.members.length} active members'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FamilyMembersScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.handshake_rounded),
                  title: const Text('Settlements & Balances'),
                  subtitle: const Text('Who owes whom & payment history'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SettlementsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notifications'),
                  subtitle: Text('${ws.unreadNotificationCount} unread'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  ),
                  title: const Text('Dark Mode'),
                  subtitle: Text(isDark ? 'Dark Navy theme' : 'Light clean theme'),
                  value: isDark,
                  onChanged: (val) =>
                      ref.read(themeModeProvider.notifier).toggleDark(val),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.currency_rupee_rounded),
                  title: const Text('Currency & Date Format'),
                  subtitle: const Text('INR (â‚¹) â€¢ DD/MM/YYYY â€¢ 12-hour'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    isFirebase ? Icons.cloud_done_rounded : Icons.storage_rounded,
                    color: AppColors.tealPrimary,
                  ),
                  title: const Text('Backend Storage'),
                  subtitle: Text(
                    isFirebase
                        ? 'Firebase Auth + Cloud Firestore'
                        : 'Local SQLite Database (Ready for Firebase sync)',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text(
              'Sign Out',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
