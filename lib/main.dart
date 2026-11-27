import 'package:flutter/material.dart';
import 'style/style.dart';
import 'app/dashhboard.dart';
import 'widgets/nav_button.dart';
import 'app/transaction.dart';
import 'app/bill.dart';
import 'app/report.dart';
import 'package:provider/provider.dart';
import 'providers/money_provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => MoneyProvider(),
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
      DashboardScreen(
        onNavigate: navigateToTab,
      ),
      const TransactionsScreen(),
      const BillsScreen(),
      const ReportsScreen(),
      const PlaceholderScreen(
        title: 'Profile',
      ),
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
      body: IndexedStack(
        index: selectedIndex,
        children: screens,
      ),

      bottomNavigationBar: CustomBottomNav(
        selectedIndex: selectedIndex,
        onItemSelected: navigateToTab,
      ),
    );
  }
}

// Temporary screen until the Profile tab is developed
class PlaceholderScreen extends StatelessWidget {
  final String title;

  const PlaceholderScreen({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
      ),
      body: Center(
        child: Text(
          '$title screen will be available soon.',
          style: const TextStyle(
            color: AppColors.grey,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}