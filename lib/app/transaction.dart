
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../style/style.dart';
import '../models/transaction_model.dart';
import '../providers/money_provider.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String selectedFilter = 'All';

  // Available transaction categories
  List<String> getCategories(String type) {
    if (type == 'Income') {
      return ['Salary', 'Freelance', 'Business', 'Other'];
    }

    return [
      'Food',
      'Transport',
      'Shopping',
      'Bills',
      'Entertainment',
      'Health',
      'Other',
    ];
  }

  // Filter transactions
  List<TransactionModel> getFilteredTransactions(
    List<TransactionModel> allTransactions,
  ) {
    if (selectedFilter == 'Income') {
      return allTransactions.where((item) => item.isIncome).toList();
    }

    if (selectedFilter == 'Expense') {
      return allTransactions.where((item) => !item.isIncome).toList();
    }

    return allTransactions;
  }

  // Format amount
  String formatAmount(double amount) {
    return 'Rs. ${amount.toStringAsFixed(0)}';
  }

  // Format date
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

  // Add transaction
  Future<void> addTransaction() async {
    final result = await showTransactionDialog();

    if (result != null && mounted) {
      context.read<MoneyProvider>().addTransaction(result);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction added successfully!'),
        ),
      );
    }
  }

  // Edit transaction
  Future<void> editTransaction(TransactionModel transaction) async {
    final result = await showTransactionDialog(
      transaction: transaction,
    );

    if (result != null && mounted) {
      context.read<MoneyProvider>().updateTransaction(
            transaction,
            result,
          );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction updated successfully!'),
        ),
      );
    }
  }

  // Reusable add/edit transaction dialog
  Future<TransactionModel?> showTransactionDialog({
    TransactionModel? transaction,
  }) async {
    final isEditing = transaction != null;

    final titleController = TextEditingController(
      text: transaction?.title ?? '',
    );

    final amountController = TextEditingController(
      text: transaction?.amount.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    String type = transaction == null
        ? 'Expense'
        : transaction.isIncome
            ? 'Income'
            : 'Expense';

    String category = transaction?.category ??
        (type == 'Income' ? 'Salary' : 'Food');

    final result = await showDialog<TransactionModel>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final categories = getCategories(type);

            return AlertDialog(
              title: Text(
                isEditing ? 'Edit Transaction' : 'Add Transaction',
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Transaction title
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Transaction Title',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.edit),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a title';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // Transaction amount
                      TextFormField(
                        controller: amountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Amount (Rs.)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.currency_rupee),
                        ),
                        validator: (value) {
                          final amount = double.tryParse(
                            value?.trim() ?? '',
                          );

                          if (amount == null || amount <= 0) {
                            return 'Enter a valid amount';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // Transaction type
                      DropdownButtonFormField<String>(
                        value: type,
                        decoration: const InputDecoration(
                          labelText: 'Transaction Type',
                          border: OutlineInputBorder(),
                        ),
                        items: ['Income', 'Expense'].map((item) {
                          return DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              type = value;
                              category = value == 'Income'
                                  ? 'Salary'
                                  : 'Food';
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 15),

                      // Transaction category
                      DropdownButtonFormField<String>(
                        value: categories.contains(category)
                            ? category
                            : categories.first,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                        items: categories.map((item) {
                          return DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              category = value;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(
                        dialogContext,
                        TransactionModel(
                          title: titleController.text.trim(),
                          category: category,
                          amount: double.parse(
                            amountController.text.trim(),
                          ),
                          date: transaction?.date ?? DateTime.now(),
                          isIncome: type == 'Income',
                        ),
                      );
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Add'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    amountController.dispose();

    return result;
  }

  // Delete transaction
  Future<void> deleteTransaction(
    TransactionModel transaction,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Transaction?'),
          content: Text(
            'Do you want to delete "${transaction.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: AppColors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      context.read<MoneyProvider>().deleteTransaction(transaction);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted successfully!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final moneyProvider = context.watch<MoneyProvider>();

    final filteredTransactions = getFilteredTransactions(
      moneyProvider.transactions,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        actions: [
          IconButton(
            onPressed: addTransaction,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primary,
              size: 27,
            ),
            tooltip: 'Add transaction',
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Track your money',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.grey,
              ),
            ),

            const SizedBox(height: 20),

            // Income and expense summary
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Total Income',
                    amount: formatAmount(moneyProvider.totalIncome),
                    icon: Icons.trending_up,
                    color: AppColors.green,
                    background: AppColors.lightGreen,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _SummaryCard(
                    title: 'Total Expenses',
                    amount: formatAmount(moneyProvider.totalExpenses),
                    icon: Icons.trending_down,
                    color: AppColors.red,
                    background: AppColors.lightRed,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Transaction history
            const Text(
              'Transaction History',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),

            const SizedBox(height: 14),

            // Transaction filters
            Wrap(
              spacing: 10,
              children: ['All', 'Income', 'Expense'].map((filter) {
                final isSelected = selectedFilter == filter;

                return ChoiceChip(
                  label: Text(filter),
                  selected: isSelected,
                  selectedColor: AppColors.lightPurple,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (selected) {
                    setState(() {
                      selectedFilter = filter;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 18),

            // Transaction list
            if (filteredTransactions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text(
                    'No transactions found.',
                    style: TextStyle(
                      color: AppColors.grey,
                    ),
                  ),
                ),
              )
            else
              ...filteredTransactions.map((item) {
                return _TransactionTile(
                  transaction: item,
                  amount: formatAmount(item.amount),
                  date: formatDate(item.date),
                  onEdit: () => editTransaction(item),
                  onDelete: () => deleteTransaction(item),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// Reusable summary card
class _SummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final Color background;

  const _SummaryCard({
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

// Reusable transaction list item
class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final String amount;
  final String date;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.transaction,
    required this.amount,
    required this.date,
    required this.onEdit,
    required this.onDelete,
  });

  // Category icons
  IconData getCategoryIcon() {
    switch (transaction.category) {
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
    final isIncome = transaction.isIncome;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: isIncome
                ? AppColors.lightGreen
                : AppColors.lightRed,
            child: Icon(
              getCategoryIcon(),
              color: isIncome ? const Color.fromARGB(255, 28, 175, 116) : const Color.fromARGB(255, 222, 76, 91),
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
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${transaction.category} • $date',
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '${isIncome ? '+' : '-'} $amount',
            style: TextStyle(
              color: isIncome ? AppColors.green : AppColors.red,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),

          // Edit and delete menu
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                onEdit();
              } else if (value == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Edit'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: AppColors.red,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Delete',
                      style: TextStyle(color: AppColors.red),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
