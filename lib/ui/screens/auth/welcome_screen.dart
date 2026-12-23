import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/demo_constants.dart';
import '../../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.navyPrimary, AppColors.navyLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppBrandLogo(size: 56),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Family Expense',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Indian Rupee (â‚¹) Ledger',
                                style: TextStyle(
                                  color: AppColors.tealAccent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Track, split, and settle every family expense transparently.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Built for Indian families with â‚¹1,50,000.00 Indian formatting, exact paise splitting, and instant PDF & Excel reports.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _FeatureTile(
                icon: Icons.pie_chart_rounded,
                title: 'Equal, Custom & Percentage Splits',
                subtitle:
                    'Accurate to the nearest paise across Father, Mother, Son & Daughter.',
                isDark: isDark,
              ),
              const SizedBox(height: 12),
              _FeatureTile(
                icon: Icons.handshake_rounded,
                title: 'Who Owes Whom & Settlements',
                subtitle:
                    'Clear individual balances, settlement confirmation, and payment reminders.',
                isDark: isDark,
              ),
              const SizedBox(height: 12),
              _FeatureTile(
                icon: Icons.picture_as_pdf_rounded,
                title: 'PDF & Excel Family Reports',
                subtitle:
                    'Daily, weekly, monthly, yearly, member & category analytics.',
                isDark: isDark,
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: authState.isBusy
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                child: const Text('Sign In to Your Account'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: authState.isBusy
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        ),
                child: const Text(
                  'Create New Account',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (!ref.watch(repositoryProvider).isFirebaseBackend) ...[
                const SizedBox(height: 14),
                TextButton.icon(
                  onPressed: authState.isBusy
                      ? null
                      : () async {
                          final ok = await ref
                              .read(authControllerProvider.notifier)
                              .signInWithEmail(
                                DemoConstants.demoEmail,
                                DemoConstants.demoPassword,
                              );
                          if (!ok && context.mounted) {
                            final err =
                                ref.read(authControllerProvider).error;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(err ?? 'Demo login failed')),
                            );
                          }
                        },
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('Explore Demo Family (Sharma Family)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.tealPrimary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.tealPrimary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
