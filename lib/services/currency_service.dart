import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/currency_model.dart';

/// Service to manage app-wide currency settings
class CurrencyService {
  static final CurrencyService instance = CurrencyService._();
  CurrencyService._();

  static const String _keyCurrencyCode = 'app_currency_code';

  Currency _currentCurrency = Currencies.aed; // Default

  /// Initialize and load saved currency
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(_keyCurrencyCode);

    if (savedCode != null) {
      _currentCurrency = Currencies.fromCode(savedCode);
      debugPrint('✅ Loaded currency: ${_currentCurrency.code}');
    } else {
      // First time - set default
      await setCurrency(Currencies.aed);
      debugPrint('ℹ️ Set default currency: AED');
    }
  }

  /// Get current currency
  Currency get current => _currentCurrency;

  /// Set new currency
  Future<void> setCurrency(Currency currency) async {
    _currentCurrency = currency;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCurrencyCode, currency.code);

    debugPrint('✅ Currency changed to: ${currency.code}');
  }

  /// Format amount with current currency
  String format(double amount, {bool showSymbol = true}) {
    return _currentCurrency.format(amount, showSymbol: showSymbol);
  }

  /// Format amount with currency code
  String formatWithCode(double amount) {
    return _currentCurrency.formatWithCode(amount);
  }

  /// Get currency symbol
  String get symbol => _currentCurrency.symbol;

  /// Get currency code
  String get code => _currentCurrency.code;

  /// Get currency name
  String get name => _currentCurrency.name;
}
