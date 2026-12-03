import 'package:flutter/material.dart';
import 'style/style.dart';
import 'app/dashhboard.dart';
import 'widgets/nav_button.dart';
import 'app/transaction.dart';
import 'app/bill.dart';
import 'app/report.dart';
import 'app/profile.dart';
import 'package:provider/provider.dart';
import 'providers/money_provider.dart';
import 'providers/profile_settings_provider.dart';
import 'services/notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MoneyProvider()),
        ChangeNotifierProvider(create: (_) => ProfileSettingsProvider()),
      ],
      child: const MyApp(),
    ),
  );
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

// Main bottom navigation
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

  // Change selected bottom navigation tab
  void navigateToTab(int index) {
    if (index < 0 || index >= screens.length) {
      return;
    }

    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: screens),

      bottomNavigationBar: CustomBottomNav(
        selectedIndex: selectedIndex,
        onItemSelected: navigateToTab,
      ),
    );
  }
}
