import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bill_model.dart';
import '../services/api_service.dart';
import '../services/notifications.dart';
import '../utils/currency_formatter.dart';

class ProfileSettingsProvider extends ChangeNotifier {
  // Used only once to transfer preferences from the previous local-storage
  // version into MySQL. New settings are saved through ApiService.
  final SharedPreferencesAsync _legacyStorage = SharedPreferencesAsync();

  static const String _nameKey = 'moneymate_profile_name';
  static const String _emailKey = 'moneymate_profile_email';
  static const String _currencyKey = 'moneymate_currency_code';
  static const String _notificationsKey = 'moneymate_notifications_enabled';

  String _name = '';
  String _email = '';
  String _currencyCode = 'NPR';
  bool _notificationsEnabled = true;
  bool _isLoading = true;
  String? _error;

  late final Future<void> _initialization;

  ProfileSettingsProvider() {
    _initialization = _loadSettings();
  }

  String get name => _name;
  String get email => _email;
  String get currencyCode => _currencyCode;
  String get currencySymbol => CurrencyFormatter.symbolFor(_currencyCode);
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> _loadSettings() async {
    try {
      await _migrateLegacyProfileSettings();

      final result = await ApiService.getProfile();
      final profile = Map<String, dynamic>.from(result['profile'] as Map);
      final settings = Map<String, dynamic>.from(result['settings'] as Map);

      _name = profile['name']?.toString() ?? '';
      _email = profile['email']?.toString() ?? '';
      _currencyCode = CurrencyFormatter.optionFor(
        settings['currencyCode']?.toString() ?? 'NPR',
      ).code;
      _notificationsEnabled = settings['notificationsEnabled'] == true;
      _error = null;

      await NotificationService.configurePreferences(
        enabled: _notificationsEnabled,
        currencyCode: _currencyCode,
      );
    } catch (error, stackTrace) {
      _error = error.toString();
      debugPrint('Could not load profile settings from MySQL: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _migrateLegacyProfileSettings() async {
    final oldName = await _legacyStorage.getString(_nameKey);
    final oldEmail = await _legacyStorage.getString(_emailKey);
    final oldCurrency = await _legacyStorage.getString(_currencyKey);
    final oldNotifications = await _legacyStorage.getBool(_notificationsKey);

    final hasLegacyData = oldName != null ||
        oldEmail != null ||
        oldCurrency != null ||
        oldNotifications != null;

    if (!hasLegacyData) return;

    // Signup now supplies the account's name and email. Do not overwrite those
    // verified account details with stale profile values from the old local-only
    // version. Only migrate the non-identity preferences.
    await ApiService.importLegacyData(
      migrationKey: 'legacy-profile-settings-v2',
      settings: (oldCurrency != null || oldNotifications != null)
          ? {
              if (oldCurrency != null) 'currencyCode': oldCurrency,
              if (oldNotifications != null)
                'notificationsEnabled': oldNotifications,
            }
          : null,
    );

    // Delete the old copy only after the backend confirms the migration.
    await _legacyStorage.remove(_nameKey);
    await _legacyStorage.remove(_emailKey);
    await _legacyStorage.remove(_currencyKey);
    await _legacyStorage.remove(_notificationsKey);
  }

  Future<void> _ensureLoaded() async {
    await _initialization;
    if (_error != null) throw ApiException(_error!);
  }

  Future<void> updatePersonalInfo({
    required String name,
    required String email,
  }) async {
    await _ensureLoaded();

    final updatedName = name.trim();
    final updatedEmail = email.trim();

    try {
      final profile = await ApiService.updateProfile(
        name: updatedName,
        email: updatedEmail,
      );

      _name = profile['name']?.toString() ?? updatedName;
      _email = profile['email']?.toString() ?? updatedEmail;
      _error = null;
      notifyListeners();
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateCurrency(
    String currencyCode, {
    required List<BillModel> bills,
  }) async {
    await _ensureLoaded();
    final selectedCurrency = CurrencyFormatter.optionFor(currencyCode);

    try {
      await ApiService.updateSettings(
        currencyCode: selectedCurrency.code,
        notificationsEnabled: _notificationsEnabled,
      );

      _currencyCode = selectedCurrency.code;
      _error = null;
      notifyListeners();

      await NotificationService.updatePreferences(
        enabled: _notificationsEnabled,
        currencyCode: _currencyCode,
        bills: bills,
      );
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateNotifications({
    required bool enabled,
    required List<BillModel> bills,
  }) async {
    await _ensureLoaded();

    try {
      await ApiService.updateSettings(
        currencyCode: _currencyCode,
        notificationsEnabled: enabled,
      );

      _notificationsEnabled = enabled;
      _error = null;
      notifyListeners();

      await NotificationService.updatePreferences(
        enabled: enabled,
        currencyCode: _currencyCode,
        bills: bills,
      );
    } catch (error) {
      _error = error.toString();
      notifyListeners();
      rethrow;
    }
  }
}
