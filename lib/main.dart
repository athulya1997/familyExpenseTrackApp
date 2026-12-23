import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/app_providers.dart';
import 'ui/screens/auth/splash_screen.dart';
import 'ui/screens/auth/welcome_screen.dart';
import 'ui/screens/family/family_setup_screen.dart';
import 'ui/screens/home/main_shell_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  runApp(const ProviderScope(child: FamilyExpenseApp()));
}

class FamilyExpenseApp extends ConsumerStatefulWidget {
  const FamilyExpenseApp({super.key});

  @override
  ConsumerState<FamilyExpenseApp> createState() => _FamilyExpenseAppState();
}

class _FamilyExpenseAppState extends ConsumerState<FamilyExpenseApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(authControllerProvider.notifier).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authControllerProvider);
    final ws = ref.watch(familyWorkspaceProvider);

    Widget root;
    if (auth.isInitializing) {
      root = const SplashScreen(key: ValueKey('splash'));
    } else if (!auth.isAuthenticated) {
      root = const WelcomeScreen(key: ValueKey('welcome'));
    } else if (ws.isLoading && ws.activeFamily == null) {
      root = const SplashScreen(key: ValueKey('loading_ws'));
    } else if (ws.activeFamily == null) {
      root = const FamilySetupScreen(key: ValueKey('setup'));
    } else {
      root = const MainShellScreen(key: ValueKey('shell'));
    }

    return MaterialApp(
      title: 'Family Expense',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: root,
      ),
    );
  }
}
