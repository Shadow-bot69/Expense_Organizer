import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bill_model.dart';
import '../models/transaction_model.dart';
import '../services/api_service.dart';
import '../services/notifications.dart';

class MoneyProvider extends ChangeNotifier {
  // SharedPreferences is used only to import data saved by the older version.
  // New and updated records are stored in MySQL through ApiService.
  final SharedPreferencesAsync _legacyStorage = SharedPreferencesAsync();

  static const String _legacyTransactionsKey = 'moneymate_transactions';
  static const String _legacyBillsKey = 'moneymate_bills';

  final List<TransactionModel> _transactions = [];
  final List<BillModel> _bills = [];

  bool _isLoading = true;
  String? _error;
  late final Future<void> _initialization;

  MoneyProvider() {
    _initialization = _loadData();
  }

  List<TransactionModel> get transactions =>
      List.unmodifiable(_transactions);

  List<BillModel> get bills => List.unmodifiable(_bills);

  bool get isLoading => _isLoading;
  String? get error => _error;

  double get totalIncome => _transactions
      .where((item) => item.isIncome)
      .fold<double>(0.0, (sum, item) => sum + item.amount);

  double get totalExpenses => _transactions
      .where((item) => !item.isIncome)
      .fold<double>(0.0, (sum, item) => sum + item.amount);

  double get totalBalance => totalIncome - totalExpenses;

  double get totalPendingBills => _bills
      .where((bill) => !bill.isPaid)
      .fold<double>(0.0, (sum, bill) => sum + bill.amount);

  Future<void> _loadData() async {
    try {
      await _migrateLegacyFinancialData();

      final transactionRows = await ApiService.getTransactions();
      final billRows = await ApiService.getBills();

      _transactions
        ..clear()
        ..addAll(transactionRows.map(TransactionModel.fromJson));

      _bills
        ..clear()
        ..addAll(billRows.map(BillModel.fromJson));

      NotificationService.setKnownBills(_bills);
      for (final bill in _bills) {
        if (!bill.isPaid) {
          unawaited(NotificationService.scheduleBillReminders(bill));
        }
      }

      _error = null;
    } catch (error, stackTrace) {
      _error = error.toString();
      debugPrint('Could not load MoneyMate data from MySQL: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _migrateLegacyFinancialData() async {
    final oldTransactions = await _legacyStorage.getString(
      _legacyTransactionsKey,
    );
    final oldBills = await _legacyStorage.getString(_legacyBillsKey);

    if (oldTransactions == null && oldBills == null) return;

    List<Map<String, dynamic>> transactions = [];
    List<Map<String, dynamic>> bills = [];

    if (oldTransactions != null) {
      final decoded = jsonDecode(oldTransactions);
      if (decoded is List) {
        transactions = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
    }

    if (oldBills != null) {
      final decoded = jsonDecode(oldBills);
      if (decoded is List) {
        bills = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
    }

    await ApiService.importLegacyData(
      migrationKey: 'legacy-financial-data-v1',
      transactions: transactions,
      bills: bills,
    );

    // Remove old copies only after MySQL confirms the import request.
    await _legacyStorage.remove(_legacyTransactionsKey);
    await _legacyStorage.remove(_legacyBillsKey);
  }

  Future<void> _ensureLoaded() async {
    await _initialization;
    if (_error != null) {
      throw ApiException(_error!);
    }
  }

  void _setError(Object error) {
    _error = error.toString();
    debugPrint('MoneyMate data operation failed: $error');
    notifyListeners();
  }

  // Transaction operations. The database response supplies the transaction ID.
  Future<void> addTransaction(TransactionModel transaction) async {
    await _ensureLoaded();
    try {
      final savedRow = await ApiService.createTransaction(transaction.toJson());
      _transactions.insert(0, TransactionModel.fromJson(savedRow));
      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> updateTransaction(
    TransactionModel oldTransaction,
    TransactionModel newTransaction,
  ) async {
    await _ensureLoaded();
    final id = oldTransaction.id;
    if (id == null) {
      throw const ApiException(
        'This transaction has no MySQL ID. Refresh the transaction list and try again.',
      );
    }

    try {
      final updated = newTransaction.copyWith(id: id);
      final savedRow = await ApiService.updateTransaction(id, updated.toJson());
      final index = _transactions.indexWhere((item) => item.id == id);
      if (index != -1) {
        _transactions[index] = TransactionModel.fromJson(savedRow);
      }
      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    await _ensureLoaded();
    final id = transaction.id;
    if (id == null) {
      throw const ApiException('This transaction has no MySQL ID.');
    }

    try {
      await ApiService.deleteTransaction(id);
      _transactions.removeWhere((item) => item.id == id);
      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  // Bill operations. MySQL generates IDs for new bills.
  Future<void> addBill(BillModel bill) async {
    await _ensureLoaded();
    try {
      final payload = bill.toJson()..remove('id');
      final savedRow = await ApiService.createBill(payload);
      final savedBill = BillModel.fromJson(savedRow);
      _bills.insert(0, savedBill);
      NotificationService.setKnownBills(_bills);

      if (!savedBill.isPaid) {
        unawaited(NotificationService.scheduleBillReminders(savedBill));
      }

      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> updateBill(BillModel oldBill, BillModel newBill) async {
    await _ensureLoaded();
    final id = oldBill.id;

    try {
      final updatedBill = newBill.copyWith(id: id);
      final savedRow = await ApiService.updateBill(id, updatedBill.toJson());
      final savedBill = BillModel.fromJson(savedRow);
      final index = _bills.indexWhere((item) => item.id == id);

      if (index != -1) {
        _bills[index] = savedBill;
      }
      NotificationService.setKnownBills(_bills);

      unawaited(NotificationService.cancelBillReminders(id));
      if (!savedBill.isPaid) {
        unawaited(NotificationService.scheduleBillReminders(savedBill));
      }

      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> deleteBill(BillModel bill) async {
    await _ensureLoaded();
    try {
      await ApiService.deleteBill(bill.id);
      _bills.removeWhere((item) => item.id == bill.id);
      NotificationService.setKnownBills(_bills);
      unawaited(NotificationService.cancelBillReminders(bill.id));
      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }

  Future<void> toggleBillPaid(BillModel bill) async {
    await _ensureLoaded();
    final updatedBill = bill.copyWith(isPaid: !bill.isPaid);

    try {
      final savedRow = await ApiService.updateBill(
        bill.id,
        updatedBill.toJson(),
      );
      final savedBill = BillModel.fromJson(savedRow);
      final index = _bills.indexWhere((item) => item.id == bill.id);

      if (index != -1) {
        _bills[index] = savedBill;
      }
      NotificationService.setKnownBills(_bills);

      if (savedBill.isPaid) {
        unawaited(NotificationService.cancelBillReminders(savedBill.id));
      } else {
        unawaited(NotificationService.scheduleBillReminders(savedBill));
      }

      _error = null;
      notifyListeners();
    } catch (error) {
      _setError(error);
      rethrow;
    }
  }
}
