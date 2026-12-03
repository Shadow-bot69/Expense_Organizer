import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/bill_model.dart';
import '../utils/currency_formatter.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static bool _notificationsEnabled = false;
  static String _currencyCode = 'NPR';
  static final Map<int, BillModel> _knownBills = {};

  static const String _channelId = 'bill_reminders';
  static const String _channelName = 'Bill Reminders';

  // Initialize the notification plugin. Preferences are loaded from MySQL
  // by ProfileSettingsProvider and passed to updatePreferences().
  static Future<void> initialize() async {
    if (_initialized) return;

    if (kIsWeb) {
      _initialized = true;
      debugPrint('Scheduled local notifications are disabled on Web.');
      return;
    }

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kathmandu'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _notifications.initialize(settings: initializationSettings);
    _initialized = true;
  }

  // Used after ProfileSettingsProvider loads preferences from MySQL.
  static Future<void> configurePreferences({
    required bool enabled,
    required String currencyCode,
  }) async {
    _notificationsEnabled = enabled;
    _currencyCode = CurrencyFormatter.optionFor(currencyCode).code;

    if (kIsWeb) return;
    if (!_initialized) await initialize();

    if (!enabled) {
      await _notifications.cancelAll();
      return;
    }

    await _requestPermissions();
    for (final bill in _knownBills.values) {
      if (!bill.isPaid) {
        await scheduleBillReminders(bill);
      }
    }
  }

  static void setKnownBills(List<BillModel> bills) {
    _knownBills
      ..clear()
      ..addEntries(bills.map((bill) => MapEntry(bill.id, bill)));
  }

  // Save the new preferences in MySQL first, then call this method to apply
  // them to reminders on supported native platforms.
  static Future<void> updatePreferences({
    required bool enabled,
    required String currencyCode,
    required List<BillModel> bills,
  }) async {
    _notificationsEnabled = enabled;
    _currencyCode = CurrencyFormatter.optionFor(currencyCode).code;
    setKnownBills(bills);

    if (kIsWeb) return;
    if (!_initialized) await initialize();

    if (!enabled) {
      await _notifications.cancelAll();
      return;
    }

    await _requestPermissions();

    for (final bill in _knownBills.values) {
      if (!bill.isPaid) {
        await scheduleBillReminders(bill);
      }
    }
  }

  static Future<void> _requestPermissions() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();

    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    await _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminders for upcoming bill payments',
      importance: Importance.max,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  // Schedule one reminder the day before and another on the due date.
  static Future<void> scheduleBillReminders(BillModel bill) async {
    _knownBills[bill.id] = bill;
    if (kIsWeb || !_notificationsEnabled || bill.isPaid) return;

    if (!_initialized) await initialize();
    if (kIsWeb || !_notificationsEnabled || bill.isPaid) return;

    await cancelBillReminders(bill.id);

    final now = tz.TZDateTime.now(tz.local);
    final dueReminder = tz.TZDateTime(
      tz.local,
      bill.dueDate.year,
      bill.dueDate.month,
      bill.dueDate.day,
      9,
    );
    final dayBeforeReminder = dueReminder.subtract(const Duration(days: 1));

    final beforeDueId = bill.id * 2;
    final dueDateId = bill.id * 2 + 1;
    final formattedAmount = CurrencyFormatter.format(
      bill.amount,
      _currencyCode,
    );

    try {
      if (dayBeforeReminder.isAfter(now)) {
        await _notifications.zonedSchedule(
          id: beforeDueId,
          title: 'Bill due tomorrow',
          body: '${bill.title} is due tomorrow. Amount: $formattedAmount',
          scheduledDate: dayBeforeReminder,
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: bill.id.toString(),
        );
      }

      if (dueReminder.isAfter(now)) {
        await _notifications.zonedSchedule(
          id: dueDateId,
          title: 'Bill due today',
          body: '${bill.title} is due today. Amount: $formattedAmount',
          scheduledDate: dueReminder,
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: bill.id.toString(),
        );
      } else if (_isSameDay(now, dueReminder)) {
        await _notifications.zonedSchedule(
          id: dueDateId,
          title: 'Bill due today',
          body: '${bill.title} is due today. Amount: $formattedAmount',
          scheduledDate: now.add(const Duration(minutes: 1)),
          notificationDetails: _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: bill.id.toString(),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Could not schedule bill reminder: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static Future<void> cancelBillReminders(int billId) async {
    if (kIsWeb || !_initialized) return;

    try {
      await _notifications.cancel(id: billId * 2);
      await _notifications.cancel(id: billId * 2 + 1);
    } catch (error) {
      debugPrint('Could not cancel bill reminders: $error');
    }
  }
}
