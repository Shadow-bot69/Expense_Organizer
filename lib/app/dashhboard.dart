import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../style/style.dart';
import '../models/transaction_model.dart';
import '../providers/money_provider.dart';
import '../providers/profile_settings_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/api_status_banner.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int>? onNavigate;

  const DashboardScreen({
    super.key,
    this.onNavigate,
  });

  String formatDate(DateTime date) {
    if (DateUtils.isSameDay(date, DateTime.now())) {
      return 'Today';
    }

    if (DateUtils.isSameDay(
      date,
      DateTime.now().subtract(const Duration(days: 1)),
    )) {
      return 'Yesterday';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Transport':
        return Icons.directions_bus;
      case 'Shopping':
        return Icons.shopping_bag_outlined;
      case 'Bills':
        return Icons.receipt_long;
      case 'Salary':
        return Icons.account_balance_wallet;
      case 'Freelance':
        return Icons.work_outline;
      case 'Business':
        return Icons.business_center;
      case 'Entertainment':
        return Icons.movie_outlined;
      case 'Health':
        return Icons.medical_services_outlined;
      default:
        return Icons.attach_money;
    }
  }

  @override
  Widget build(BuildContext context) {
    final moneyProvider = context.watch<MoneyProvider>();
    final profileSettings = context.watch<ProfileSettingsProvider>();
    String formatAmount(double amount) => CurrencyFormatter.format(
      amount,
      profileSettings.currencyCode,
    );

    final recentTransactions =
        moneyProvider.transactions.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MoneyMate',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => onNavigate?.call(2),
            tooltip: 'View bills',
            icon: const Icon(
              Icons.notifications_none,
              color: AppColors.primary,
              size: 27,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ApiStatusBanner(
              isLoading: moneyProvider.isLoading,
              error: moneyProvider.error,
            ),
            // Welcome heading
            const Text(
              'Welcome back!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Here is your financial overview.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.grey,
              ),
            ),

            const SizedBox(height: 22),

            // Total balance card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Balance',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 10),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatAmount(moneyProvider.totalBalance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Divider(color: Colors.white30),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _BalanceItem(
                          title: 'Income',
                          amount: formatAmount(
                            moneyProvider.totalIncome,
                          ),
                          icon: Icons.arrow_downward,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: _BalanceItem(
                          title: 'Expenses',
                          amount: formatAmount(
                            moneyProvider.totalExpenses,
                          ),
                          icon: Icons.arrow_upward,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Quick Actions heading
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),

            const SizedBox(height: 15),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    title: 'Transactions',
                    icon: Icons.swap_horiz,
                    color: AppColors.primary,
                    background: AppColors.lightPurple,
                    onTap: () => onNavigate?.call(1),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _QuickAction(
                    title: 'Bills',
                    icon: Icons.receipt_long,
                    color: AppColors.red,
                    background: AppColors.lightRed,
                    onTap: () => onNavigate?.call(2),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _QuickAction(
                    title: 'Reports',
                    icon: Icons.bar_chart,
                    color: AppColors.green,
                    background: AppColors.lightGreen,
                    onTap: () => onNavigate?.call(3),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Recent transactions heading
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),

                TextButton(
                  onPressed: () => onNavigate?.call(1),
                  child: const Text(
                    'See All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Recent transaction list
            if (recentTransactions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text(
                    'No transactions yet.',
                    style: TextStyle(
                      color: AppColors.grey,
                    ),
                  ),
                ),
              )
            else
              ...recentTransactions.map(
                (transaction) => _RecentTransactionTile(
                  transaction: transaction,
                  amount: formatAmount(transaction.amount),
                  date: formatDate(transaction.date),
                  icon: getCategoryIcon(transaction.category),
                ),
              ),

            const SizedBox(height: 20),

            // Pending bills preview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pending Bills',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),

                TextButton(
                  onPressed: () => onNavigate?.call(2),
                  child: const Text(
                    'View All',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            _PendingBillsCard(
              pendingAmount: formatAmount(
                moneyProvider.totalPendingBills,
              ),
              pendingCount: moneyProvider.bills
                  .where((bill) => !bill.isPaid)
                  .length,
              onTap: () => onNavigate?.call(2),
            ),
          ],
        ),
      ),
    );
  }
}

// Income and expense item inside the balance card
class _BalanceItem extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;

  const _BalanceItem({
    required this.title,
    required this.amount,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

// Reusable quick action
class _QuickAction extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Color background;
  final VoidCallback onTap;

  const _QuickAction({
    required this.title,
    required this.icon,
    required this.color,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 5,
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: background,
                child: Icon(
                  icon,
                  color: color,
                ),
              ),

              const SizedBox(height: 9),

              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Recent transaction item
class _RecentTransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final String amount;
  final String date;
  final IconData icon;

  const _RecentTransactionTile({
    required this.transaction,
    required this.amount,
    required this.date,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.isIncome;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isIncome
                ? AppColors.lightGreen
                : AppColors.lightRed,
            child: Icon(
              icon,
              color: isIncome
                  ? AppColors.green
                  : AppColors.red,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '${transaction.category} • $date',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '${isIncome ? '+' : '-'} $amount',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isIncome
                  ? AppColors.green
                  : AppColors.red,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// Pending bills preview card
class _PendingBillsCard extends StatelessWidget {
  final String pendingAmount;
  final int pendingCount;
  final VoidCallback onTap;

  const _PendingBillsCard({
    required this.pendingAmount,
    required this.pendingCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.lightRed,
                child: Icon(
                  Icons.pending_actions,
                  color: AppColors.red,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Unpaid bills',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '$pendingCount bill(s) pending',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    pendingAmount,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.red,
                    ),
                  ),

                  const SizedBox(height: 5),

                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: AppColors.grey,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}