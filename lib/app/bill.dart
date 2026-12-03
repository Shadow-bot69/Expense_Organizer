import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../style/style.dart';
import '../models/bill_model.dart';
import '../providers/money_provider.dart';
import '../providers/profile_settings_provider.dart';
import '../utils/currency_formatter.dart';
import '../widgets/api_status_banner.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  String selectedFilter = 'All';

  final List<String> categories = [
    'Rent',
    'Electricity',
    'Internet',
    'Phone',
    'Subscription',
    'Other',
  ];

  // Format date
  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Get bills according to selected filter
  List<BillModel> getFilteredBills(List<BillModel> allBills) {
    if (selectedFilter == 'Pending') {
      return allBills.where((bill) => !bill.isPaid).toList();
    }

    if (selectedFilter == 'Paid') {
      return allBills.where((bill) => bill.isPaid).toList();
    }

    return allBills;
  }

  // Add a new bill
  Future<void> addBill() async {
    final result = await showBillDialog();

    if (result != null && mounted) {
      try {
        await context.read<MoneyProvider>().addBill(result);
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bill added successfully!')));
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add bill: $error')),
        );
      }
    }
  }

  // Edit an existing bill
  Future<void> editBill(BillModel bill) async {
    final result = await showBillDialog(bill: bill);

    if (result != null && mounted) {
      try {
        await context.read<MoneyProvider>().updateBill(bill, result);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bill updated successfully!')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update bill: $error')),
        );
      }
    }
  }

  // Reusable add/edit bill dialog
  Future<BillModel?> showBillDialog({BillModel? bill}) async {
    final isEditing = bill != null;
    final currencySymbol = context.read<ProfileSettingsProvider>().currencySymbol;

    final titleController = TextEditingController(text: bill?.title ?? '');

    final amountController = TextEditingController(
      text: bill?.amount.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    String category = bill?.category ?? 'Rent';
    DateTime selectedDueDate = bill?.dueDate ?? DateTime.now();

    final result = await showDialog<BillModel>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Bill' : 'Add New Bill'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Bill title
                      TextFormField(
                        controller: titleController,
                        decoration: const InputDecoration(
                          labelText: 'Bill Name',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.receipt_long),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a bill name';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // Bill amount
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Amount ($currencySymbol)',
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.payments_outlined),
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value?.trim() ?? '');

                          if (amount == null || amount <= 0) {
                            return 'Enter a valid amount';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // Bill category
                      DropdownButtonFormField<String>(
                        initialValue: categories.contains(category)
                            ? category
                            : 'Other',
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category_outlined),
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

                      const SizedBox(height: 15),

                      // Due date selector
                      InkWell(
                        onTap: () async {
                          final pickedDate = await showDatePicker(
                            context: dialogContext,
                            initialDate: selectedDueDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );

                          if (pickedDate != null) {
                            setDialogState(() {
                              selectedDueDate = pickedDate;
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Due Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_month),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(formatDate(selectedDueDate)),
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
                        BillModel(
                          title: titleController.text.trim(),
                          category: category,
                          amount: double.parse(amountController.text.trim()),
                          dueDate: selectedDueDate,
                          isPaid: bill?.isPaid ?? false,
                        ),
                      );
                    }
                  },
                  child: Text(isEditing ? 'Update' : 'Add Bill'),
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

  // Delete a bill after confirmation
  Future<void> deleteBill(BillModel bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Bill?'),
          content: Text('Do you want to delete "${bill.title}"?'),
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
        await context.read<MoneyProvider>().deleteBill(bill);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bill deleted successfully!')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete bill: $error')),
        );
      }
    }
  }

  // Mark a bill as paid or unpaid
  Future<void> togglePaidStatus(BillModel bill) async {
    try {
      await context.read<MoneyProvider>().toggleBillPaid(bill);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            bill.isPaid ? 'Bill marked as unpaid' : 'Bill marked as paid',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update bill status: $error')),
      );
    }
  }

  // Get due date status
  String getDueStatus(BillModel bill) {
    if (bill.isPaid) {
      return 'Paid';
    }

    final today = DateUtils.dateOnly(DateTime.now());
    final dueDate = DateUtils.dateOnly(bill.dueDate);
    final difference = dueDate.difference(today).inDays;

    if (difference < 0) {
      return 'Overdue by ${difference.abs()} days';
    }

    if (difference == 0) {
      return 'Due today';
    }

    if (difference == 1) {
      return 'Due tomorrow';
    }

    return 'Due in $difference days';
  }

  @override
  Widget build(BuildContext context) {
    final moneyProvider = context.watch<MoneyProvider>();
    final profileSettings = context.watch<ProfileSettingsProvider>();
    String formatAmount(double amount) => CurrencyFormatter.format(
      amount,
      profileSettings.currencyCode,
    );
    final allBills = moneyProvider.bills;

    final filteredBills = getFilteredBills(allBills);

    final paidCount = allBills.where((bill) => bill.isPaid).length;
    final pendingCount = allBills.length - paidCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Bills & Reminders',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text),
        ),
        actions: [
          IconButton(
            onPressed: addBill,
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primary,
              size: 27,
            ),
            tooltip: 'Add bill',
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
              'Manage your upcoming payments',
              style: TextStyle(fontSize: 14, color: AppColors.grey),
            ),

            const SizedBox(height: 20),

            // Pending bills summary
            _BillSummaryCard(
              title: 'Total Pending Bills',
              amount: formatAmount(moneyProvider.totalPendingBills),
              icon: Icons.pending_actions,
              color: AppColors.red,
              background: AppColors.lightRed,
            ),

            const SizedBox(height: 14),

            // Paid and pending counts
            Row(
              children: [
                Expanded(
                  child: _BillCountCard(
                    title: 'Pending',
                    count: pendingCount,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BillCountCard(
                    title: 'Paid',
                    count: paidCount,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Bills heading
            const Text(
              'Your Bills',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),

            const SizedBox(height: 14),

            // Filter chips
            Wrap(
              spacing: 10,
              children: ['All', 'Pending', 'Paid'].map((filter) {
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

            // Bill list
            if (filteredBills.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text(
                    'No bills found.',
                    style: TextStyle(color: AppColors.grey),
                  ),
                ),
              )
            else
              ...filteredBills.map((bill) {
                return _BillTile(
                  bill: bill,
                  amount: formatAmount(bill.amount),
                  dueDate: formatDate(bill.dueDate),
                  dueStatus: getDueStatus(bill),
                  onEdit: () => editBill(bill),
                  onDelete: () => deleteBill(bill),
                  onTogglePaid: () => togglePaidStatus(bill),
                );
              }),
          ],
        ),
      ),
    );
  }
}

// Pending bill amount card
class _BillSummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final Color background;

  const _BillSummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: background,
            child: Icon(icon, color: color),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 13, color: AppColors.grey),
                ),
                const SizedBox(height: 6),
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Paid and pending count card
class _BillCountCard extends StatelessWidget {
  final String title;
  final int count;
  final Color color;

  const _BillCountCard({
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13, color: AppColors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// Individual bill item
class _BillTile extends StatelessWidget {
  final BillModel bill;
  final String amount;
  final String dueDate;
  final String dueStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTogglePaid;

  const _BillTile({
    required this.bill,
    required this.amount,
    required this.dueDate,
    required this.dueStatus,
    required this.onEdit,
    required this.onDelete,
    required this.onTogglePaid,
  });

  // Category icon
  IconData getCategoryIcon() {
    switch (bill.category) {
      case 'Rent':
        return Icons.home_outlined;
      case 'Electricity':
        return Icons.electric_bolt;
      case 'Internet':
        return Icons.wifi;
      case 'Phone':
        return Icons.phone_android;
      case 'Subscription':
        return Icons.subscriptions_outlined;
      default:
        return Icons.receipt_long;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOverdue =
        !bill.isPaid &&
        DateUtils.dateOnly(bill.dueDate)
            .isBefore(DateUtils.dateOnly(DateTime.now()));

    final statusColor = bill.isPaid
        ? AppColors.green
        : isOverdue
        ? AppColors.red
        : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Bill category icon
          CircleAvatar(
            radius: 23,
            backgroundColor: bill.isPaid
                ? AppColors.lightGreen
                : AppColors.lightRed,
            child: Icon(
              getCategoryIcon(),
              color: bill.isPaid ? AppColors.green : AppColors.red,
            ),
          ),

          const SizedBox(width: 12),

          // Bill details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${bill.category} • Due: $dueDate',
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),

                const SizedBox(height: 5),

                Text(
                  dueStatus,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 5),

          // Amount and paid status button
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),

              IconButton(
                onPressed: onTogglePaid,
                tooltip: bill.isPaid ? 'Mark as unpaid' : 'Mark as paid',
                icon: Icon(
                  bill.isPaid
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: bill.isPaid ? AppColors.green : AppColors.grey,
                ),
              ),
            ],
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
                    Text(
                      'Delete',
                      style: TextStyle(
                        color: Color.fromARGB(255, 232, 86, 101),
                      ),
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
