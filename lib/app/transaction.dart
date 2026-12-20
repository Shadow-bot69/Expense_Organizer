import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../style/style.dart';
import '../models/transaction_model.dart';
import '../providers/money_provider.dart';
import '../providers/profile_settings_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/api_status_banner.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String selectedFilter = 'All';

  // Available categories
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
      try {
        await context.read<MoneyProvider>().addTransaction(result);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction added successfully!')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add transaction: $error')),
        );
      }
    }
  }

  // Edit transaction
  Future<void> editTransaction(TransactionModel transaction) async {
    final result = await showTransactionDialog(transaction: transaction);

    if (result != null && mounted) {
      try {
        await context.read<MoneyProvider>().updateTransaction(
          transaction,
          result,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction updated successfully!')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update transaction: $error')),
        );
      }
    }
  }

  // Reusable add/edit transaction dialog.
  // The dialog widget owns its controllers and disposes them only when
  // Flutter removes the dialog from the widget tree.
  Future<TransactionModel?> showTransactionDialog({
    TransactionModel? transaction,
  }) {
    final currencySymbol =
        context.read<ProfileSettingsProvider>().currencySymbol;

    return showDialog<TransactionModel>(
      context: context,
      builder: (_) => _TransactionDialog(
        transaction: transaction,
        currencySymbol: currencySymbol,
        formatDate: formatDate,
      ),
    );
  }

  // Delete transaction
  Future<void> deleteTransaction(TransactionModel transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Transaction?'),
          content: Text('Do you want to delete "${transaction.title}"?'),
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
      try {
        await context.read<MoneyProvider>().deleteTransaction(transaction);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction deleted successfully!')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete transaction: $error')),
        );
      }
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

    final filteredTransactions = getFilteredTransactions(
      moneyProvider.transactions,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transactions',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text),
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
            ApiStatusBanner(
              isLoading: moneyProvider.isLoading,
              error: moneyProvider.error,
            ),
            const Text(
              'Track your money',
              style: TextStyle(fontSize: 14, color: AppColors.grey),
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

            // Transaction history heading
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
                    color: isSelected ? AppColors.primary : AppColors.grey,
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
                    style: TextStyle(color: AppColors.grey),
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

// Add/edit transaction dialog. Keeping the controllers inside this
// StatefulWidget prevents them from being disposed while TextFormFields
// are still being removed during the dialog closing animation.
class _TransactionDialog extends StatefulWidget {
  final TransactionModel? transaction;
  final String currencySymbol;
  final String Function(DateTime date) formatDate;

  const _TransactionDialog({
    required this.transaction,
    required this.currencySymbol,
    required this.formatDate,
  });

  @override
  State<_TransactionDialog> createState() => _TransactionDialogState();
}

class _TransactionDialogState extends State<_TransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _type;
  late String _category;
  late DateTime _selectedDate;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();

    final transaction = widget.transaction;
    _titleController = TextEditingController(
      text: transaction?.title ?? '',
    );
    _amountController = TextEditingController(
      text: transaction?.amount.toString() ?? '',
    );

    _type = transaction == null
        ? 'Expense'
        : transaction.isIncome
            ? 'Income'
            : 'Expense';
    _category = transaction?.category ??
        (_type == 'Income' ? 'Salary' : 'Food');
    _selectedDate = transaction?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  List<String> _getCategories() {
    if (_type == 'Income') {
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

  Future<void> _selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (!mounted || pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      TransactionModel(
        title: _titleController.text.trim(),
        category: _category,
        amount: double.parse(_amountController.text.trim()),
        date: _selectedDate,
        isIncome: _type == 'Income',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _getCategories();

    return AlertDialog(
      title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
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
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount (${widget.currencySymbol})',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  final amount = double.tryParse(value?.trim() ?? '');
                  if (amount == null || !amount.isFinite || amount <= 0) {
                    return 'Enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                initialValue: _type,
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
                  if (value == null) return;
                  setState(() {
                    _type = value;
                    _category = value == 'Income' ? 'Salary' : 'Food';
                  });
                },
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                key: ValueKey(_type),
                initialValue: categories.contains(_category)
                    ? _category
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
                  if (value == null) return;
                  setState(() {
                    _category = value;
                  });
                },
              ),
              const SizedBox(height: 15),
              InkWell(
                onTap: _selectDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Transaction Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_month),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(widget.formatDate(_selectedDate)),
                      const Icon(Icons.date_range),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(_isEditing ? 'Update' : 'Add'),
        ),
      ],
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
            style: const TextStyle(fontSize: 12, color: AppColors.grey),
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
              color: isIncome ? AppColors.green : AppColors.red,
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
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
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
              const PopupMenuItem<String>(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Edit'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: AppColors.red, size: 20),
                    SizedBox(width: 10),
                    Text('Delete', style: TextStyle(color: AppColors.red)),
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
