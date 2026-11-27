import 'package:flutter/foundation.dart';

import '../models/transaction_model.dart';
import '../models/bill_model.dart';

class MoneyProvider extends ChangeNotifier {
  // Sample transactions
  final List<TransactionModel> _transactions = [
    TransactionModel(
      title: 'Monthly Salary',
      category: 'Salary',
      amount: 65000,
      date: DateTime.now().subtract(const Duration(days: 1)),
      isIncome: true,
    ),
    TransactionModel(
      title: 'Freelance Work',
      category: 'Freelance',
      amount: 5000,
      date: DateTime.now().subtract(const Duration(days: 3)),
      isIncome: true,
    ),
    TransactionModel(
      title: 'Grocery Shopping',
      category: 'Food',
      amount: 2500,
      date: DateTime.now(),
      isIncome: false,
    ),
    TransactionModel(
      title: 'Internet Bill',
      category: 'Bills',
      amount: 1500,
      date: DateTime.now().subtract(const Duration(days: 2)),
      isIncome: false,
    ),
    TransactionModel(
      title: 'Transport',
      category: 'Transport',
      amount: 500,
      date: DateTime.now().subtract(const Duration(days: 4)),
      isIncome: false,
    ),
  ];

  // Sample bills
  final List<BillModel> _bills = [
    BillModel(
      title: 'House Rent',
      category: 'Rent',
      amount: 15000,
      dueDate: DateTime.now().add(const Duration(days: 5)),
    ),
    BillModel(
      title: 'Electricity Bill',
      category: 'Electricity',
      amount: 2500,
      dueDate: DateTime.now().add(const Duration(days: 2)),
    ),
    BillModel(
      title: 'Internet Bill',
      category: 'Internet',
      amount: 1500,
      dueDate: DateTime.now().subtract(const Duration(days: 2)),
    ),
    BillModel(
      title: 'Mobile Recharge',
      category: 'Phone',
      amount: 500,
      dueDate: DateTime.now().add(const Duration(days: 10)),
      isPaid: true,
    ),
  ];

  // Get all transactions
  List<TransactionModel> get transactions =>
      List.unmodifiable(_transactions);

  // Get all bills
  List<BillModel> get bills => List.unmodifiable(_bills);

  // Calculate total income
  double get totalIncome => _transactions
      .where((item) => item.isIncome)
      .fold<double>(0.0, (sum, item) => sum + item.amount);

  // Calculate total expenses
  double get totalExpenses => _transactions
      .where((item) => !item.isIncome)
      .fold<double>(0.0, (sum, item) => sum + item.amount);

  // Calculate available balance
  double get totalBalance => totalIncome - totalExpenses;

  // Add a transaction
  void addTransaction(TransactionModel transaction) {
    _transactions.insert(0, transaction);
    notifyListeners();
  }

  // Delete a transaction
  void deleteTransaction(TransactionModel transaction) {
    _transactions.remove(transaction);
    notifyListeners();
  }

  // Update a transaction
  void updateTransaction(
    TransactionModel oldTransaction,
    TransactionModel newTransaction,
  ) {
    final index = _transactions.indexOf(oldTransaction);

    if (index != -1) {
      _transactions[index] = newTransaction;
      notifyListeners();
    }
  }

  // Add a bill
  void addBill(BillModel bill) {
    _bills.insert(0, bill);
    notifyListeners();
  }

  // Update an existing bill
  void updateBill(
    BillModel oldBill,
    BillModel newBill,
  ) {
    final index = _bills.indexOf(oldBill);

    if (index != -1) {
      _bills[index] = newBill;
      notifyListeners();
    }
  }

  // Delete a bill
  void deleteBill(BillModel bill) {
    _bills.remove(bill);
    notifyListeners();
  }

  // Mark a bill as paid or unpaid
  void toggleBillPaid(BillModel bill) {
    final index = _bills.indexOf(bill);

    if (index != -1) {
      _bills[index] = bill.copyWith(
        isPaid: !bill.isPaid,
      );
      notifyListeners();
    }
  }

  // Calculate total unpaid bills
  double get totalPendingBills => _bills
      .where((bill) => !bill.isPaid)
      .fold<double>(0.0, (sum, bill) => sum + bill.amount);
}