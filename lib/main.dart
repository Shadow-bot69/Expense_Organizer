import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/bill.dart';
import 'app/dashhboard.dart';
import 'app/profile.dart';
import 'app/report.dart';
import 'app/transaction.dart';
import 'providers/auth_provider.dart';
import 'providers/money_provider.dart';
import 'providers/profile_settings_provider.dart';
import 'services/notifications.dart';
import 'style/style.dart';
import 'widgets/due_bill_alert.dart';
import 'widgets/nav_button.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.initialize();

  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: const MoneyMateBootstrap(),
    ),
  );
}

/// Recreates account-scoped providers whenever the signed-in account changes.
/// This prevents one user's transactions/settings remaining in memory after
/// logout and a different user signing in.
class MoneyMateBootstrap extends StatelessWidget {
  const MoneyMateBootstrap({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return MultiProvider(
      key: ValueKey(auth.sessionVersion),
      providers: [
        ChangeNotifierProvider(create: (_) => MoneyProvider()),
        ChangeNotifierProvider(create: (_) => ProfileSettingsProvider()),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MoneyMate',
      theme: AppTheme.lightTheme,
      home: const MainNavigation(),
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();
    screens = [
      DashboardScreen(onNavigate: navigateToTab),
      const TransactionsScreen(),
      const BillsScreen(),
      const ReportsScreen(),
      const ProfileScreen(),
    ];
  }

  void navigateToTab(int index) {
    if (index < 0 || index >= screens.length) return;
    setState(() => selectedIndex = index);
  }

  Widget _buildBody(AuthProvider auth) {
    if (auth.isInitializing) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!auth.isAuthenticated) {
      if (selectedIndex == 4) {
        // Only the Profile tab builds the login/signup form while logged out.
        return screens[4];
      }

      return _SignInRequiredView(onSignIn: () => navigateToTab(4));
    }

    return DueBillAlertListener(
      onViewBills: () => navigateToTab(2),
      child: IndexedStack(index: selectedIndex, children: screens),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: _buildBody(auth),
      bottomNavigationBar: CustomBottomNav(
        selectedIndex: selectedIndex,
        onItemSelected: navigateToTab,
      ),
    );
  }
}

class _SignInRequiredView extends StatelessWidget {
  final VoidCallback onSignIn;

  const _SignInRequiredView({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: AppColors.lightPurple,
                child: const Icon(
                  Icons.lock_outline,
                  color: AppColors.primary,
                  size: 38,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Sign in to MoneyMate',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Log in or create an account from the Profile tab to view and manage your financial records.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.login),
                label: const Text('Go to Login / Sign Up'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
