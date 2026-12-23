import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../providers/app_providers.dart';

class FamilySetupScreen extends ConsumerStatefulWidget {
  final bool canPop;
  const FamilySetupScreen({super.key, this.canPop = false});

  @override
  ConsumerState<FamilySetupScreen> createState() => _FamilySetupScreenState();
}

class _FamilySetupScreenState extends ConsumerState<FamilySetupScreen> {
  final _createFormKey = GlobalKey<FormState>();
  final _joinFormKey = GlobalKey<FormState>();
  final _familyNameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _relationCreateCtrl = TextEditingController(text: 'Father');
  final _inviteCtrl = TextEditingController();
  final _relationJoinCtrl = TextEditingController(text: 'Member');
  bool _isBusy = false;

  @override
  void dispose() {
    _familyNameCtrl.dispose();
    _descCtrl.dispose();
    _relationCreateCtrl.dispose();
    _inviteCtrl.dispose();
    _relationJoinCtrl.dispose();
    super.dispose();
  }

  Future<void> _createFamily() async {
    if (!_createFormKey.currentState!.validate()) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(familyWorkspaceProvider.notifier).createFamily(
            name: _familyNameCtrl.text,
            description: _descCtrl.text,
            relationLabel: _relationCreateCtrl.text,
          );
      if (mounted && widget.canPop) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _joinFamily() async {
    if (!_joinFormKey.currentState!.validate()) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(familyWorkspaceProvider.notifier).joinFamily(
            inviteCode: _inviteCtrl.text,
            relationLabel: _relationJoinCtrl.text,
          );
      if (mounted && widget.canPop) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Family Group Setup'),
          actions: [
            if (!widget.canPop)
              IconButton(
                tooltip: 'Sign Out',
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
                icon: const Icon(Icons.logout_rounded),
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Create Family'),
              Tab(text: 'Join via Code'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _createFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      color: AppColors.navyPrimary,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Namaste, ${user?.fullName ?? 'Member'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Create your family group in INR (â‚¹). You will be assigned the Admin role and get a shareable invite code.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _familyNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Family Group Name',
                        hintText: 'e.g. Sharma Family',
                        prefixIcon: Icon(Icons.home_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Enter a family name'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _relationCreateCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Your Role / Relation',
                        hintText: 'e.g. Father, Mother, Son',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
                        hintText: 'Monthly household bills & shared expenses',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _isBusy ? null : _createFamily,
                      icon: const Icon(Icons.group_add_rounded),
                      label: const Text('Create Family Group'),
                    ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _joinFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Ask your Family Admin for the invitation code (e.g. FAM-SHRM26) to join an existing family group.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _inviteCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Invitation Code',
                        hintText: 'FAM-XXXXXX',
                        prefixIcon: Icon(Icons.vpn_key_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().length < 4)
                          ? 'Enter a valid invitation code'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _relationJoinCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Your Relation',
                        hintText: 'e.g. Mother, Son, Daughter',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _isBusy ? null : _joinFamily,
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Join Family Group'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
