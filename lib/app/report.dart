import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../style/style.dart';
import '../providers/money_provider.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  String formatAmount(double amount) {
    return 'Rs. ${amount.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    // Get shared financial data
    final moneyProvider = context.watch<MoneyProvider>();

    final totalIncome = moneyProvider.totalIncome;
    final totalExpenses = moneyProvider.totalExpenses;
    final savings = totalIncome - totalExpenses;

    final savingsRate = totalIncome > 0
        ? savings / totalIncome
        : 0.0;

    // Calculate spending by category
    final Map<String, double> expensesByCategory = {};

    for (final transaction in moneyProvider.transactions) {
      if (!transaction.isIncome) {
        expensesByCategory.update(
          transaction.category,
          (value) => value + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      }
    }

    final categoryEntries = expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Calculate expenses for the last six months
    final now = DateTime.now();

    final monthlyExpenses = List.generate(6, (index) {
      final monthDate = DateTime(
        now.year,
        now.month - (5 - index),
        1,
      );

      final amount = moneyProvider.transactions
          .where((transaction) {
            return !transaction.isIncome &&
                transaction.date.year == monthDate.year &&
                transaction.date.month == monthDate.month;
          })
          .fold<double>(
            0.0,
            (sum, transaction) => sum + transaction.amount,
          );

      return _MonthExpense(
        month: _getMonthName(monthDate.month),
        amount: amount,
      );
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reports & Analytics',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Understand your finances',
              style: TextStyle(
                color: AppColors.grey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 20),

            // Savings summary card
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
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Net Savings',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    formatAmount(savings),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Row(
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        color: Colors.white,
                        size: 19,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Income minus expenses',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // Financial overview
            const Text(
              'Financial Overview',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _OverviewCard(
                    title: 'Income',
                    amount: formatAmount(totalIncome),
                    icon: Icons.trending_up,
                    color: AppColors.green,
                    background: AppColors.lightGreen,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _OverviewCard(
                    title: 'Expenses',
                    amount: formatAmount(totalExpenses),
                    icon: Icons.trending_down,
                    color: AppColors.red,
                    background: AppColors.lightRed,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Monthly expense chart
            const Text(
              'Monthly Expenses',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Your expenses over the last six months',
              style: TextStyle(
                color: AppColors.grey,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 15),

            _MonthlyExpenseChart(
              expenses: monthlyExpenses,
            ),

            const SizedBox(height: 28),

            // Category breakdown
            const Text(
              'Spending by Category',
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'See where your money goes',
              style: TextStyle(
                color: AppColors.grey,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 16),

            if (categoryEntries.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(25),
                  child: Text(
                    'No expense records available yet.',
                    style: TextStyle(
                      color: AppColors.grey,
                    ),
                  ),
                ),
              )
            else
              ...categoryEntries.map((entry) {
                final percentage = totalExpenses > 0
                    ? entry.value / totalExpenses
                    : 0.0;

                return _CategoryRow(
                  title: entry.key,
                  amount: formatAmount(entry.value),
                  percentage: percentage,
                  icon: _getCategoryIcon(entry.key),
                  color: _getCategoryColor(entry.key),
                );
              }),

            const SizedBox(height: 28),

            // Savings summary
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: AppColors.green,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Savings Summary',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.text,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Your current savings are ${formatAmount(savings)}.',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Savings rate',
                    style: TextStyle(
                      color: AppColors.grey,
                      fontSize: 12,
                    ),
                  ),

                  const SizedBox(height: 7),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: savingsRate.clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: Colors.white,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(
                        AppColors.green,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${(savingsRate * 100).toStringAsFixed(1)}% saved',
                    style: const TextStyle(
                      color: AppColors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Month names
  static String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return months[month - 1];
  }

  // Category icons
  static IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Transport':
        return Icons.directions_bus;
      case 'Shopping':
        return Icons.shopping_bag_outlined;
      case 'Bills':
        return Icons.receipt_long;
      case 'Entertainment':
        return Icons.movie_outlined;
      case 'Health':
        return Icons.medical_services_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  // Category colors
  static Color _getCategoryColor(String category) {
    switch (category) {
      case 'Food':
        return Colors.orange;
      case 'Transport':
        return AppColors.green;
      case 'Shopping':
        return AppColors.primary;
      case 'Bills':
        return AppColors.red;
      case 'Entertainment':
        return Colors.blue;
      case 'Health':
        return Colors.teal;
      default:
        return AppColors.grey;
    }
  }
}

// Monthly expense data
class _MonthExpense {
  final String month;
  final double amount;

  const _MonthExpense({
    required this.month,
    required this.amount,
  });
}

// Monthly expense chart
class _MonthlyExpenseChart extends StatelessWidget {
  final List<_MonthExpense> expenses;

  const _MonthlyExpenseChart({
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    double maxAmount = 0;

    for (final expense in expenses) {
      if (expense.amount > maxAmount) {
        maxAmount = expense.amount;
      }
    }

    if (maxAmount == 0) {
      maxAmount = 1;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: expenses.map((expense) {
            final barHeight =
                (expense.amount / maxAmount) * 115;

            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    expense.amount == 0
                        ? '0'
                        : '${(expense.amount / 1000).toStringAsFixed(1)}k',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.grey,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(
                    width: 23,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: expense.month ==
                              _getCurrentMonth()
                          ? AppColors.primary
                          : AppColors.lightPurple,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),

                  const SizedBox(height: 9),

                  Text(
                    expense.month,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.grey,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _getCurrentMonth() {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return months[DateTime.now().month - 1];
  }
}

// Financial overview card
class _OverviewCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final Color background;

  const _OverviewCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: background,
            child: Icon(icon, color: color),
          ),

          const SizedBox(height: 13),

          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.grey,
            ),
          ),

          const SizedBox(height: 6),

          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Spending category row
class _CategoryRow extends StatelessWidget {
  final String title;
  final String amount;
  final double percentage;
  final IconData icon;
  final Color color;

  const _CategoryRow({
    required this.title,
    required this.amount,
    required this.percentage,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withOpacity(0.12),
                child: Icon(
                  icon,
                  color: color,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
              ),

              Text(
                amount,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: AppColors.background,
              valueColor:
                  AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
