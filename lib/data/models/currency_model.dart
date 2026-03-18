/// Currency model with symbol, code, and formatting
class Currency {
  final String code;
  final String symbol;
  final String name;
  final String locale; // For number formatting
  final int decimals;
  final String? pngAsset;

  const Currency({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
    this.decimals = 2,
    this.pngAsset,
  });

  /// Format amount with currency symbol
  String format(double amount, {bool showSymbol = true}) {
    final formatted = _formatNumber(amount);
    return showSymbol ? '$symbol $formatted' : formatted;
  }

  /// Format amount with currency code
  String formatWithCode(double amount) {
    return '$code ${_formatNumber(amount)}';
  }

  String _formatNumber(double amount) {
    final parts = amount.toStringAsFixed(decimals).split('.');
    final intPart = parts[0];
    final decimalPart = decimals > 0 ? parts[1] : '';

    // Add thousand separators based on locale
    String formatted = '';
    int count = 0;

    for (int i = intPart.length - 1; i >= 0; i--) {
      if (count == 3) {
        formatted = _getSeparator() + formatted;
        count = 0;
      }
      formatted = intPart[i] + formatted;
      count++;
    }

    if (decimals > 0) {
      formatted += _getDecimalSeparator() + decimalPart;
    }

    return formatted;
  }

  String _getSeparator() {
    // European style uses period, most others use comma
    if (locale.startsWith('de') ||
        locale.startsWith('es') ||
        locale.startsWith('fr') ||
        locale.startsWith('it')) {
      return '.';
    }
    return ',';
  }

  String _getDecimalSeparator() {
    // European style uses comma, most others use period
    if (locale.startsWith('de') ||
        locale.startsWith('es') ||
        locale.startsWith('fr') ||
        locale.startsWith('it')) {
      return ',';
    }
    return '.';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Currency &&
          runtimeType == other.runtimeType &&
          code == other.code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => '$code ($symbol)';
}

/// Predefined currencies
class Currencies {
  // Major currencies with proper symbols and locales
  static const aed = Currency(
    code: 'AED',
    symbol: 'د.إ',
    name: 'UAE Dirham',
    locale: 'ar_AE',
    pngAsset: 'assets/icon/aed-symbol.png',
  );

  static const inr = Currency(
    code: 'INR',
    symbol: '₹',
    name: 'Indian Rupee',
    locale: 'en_IN',
  );

  static const usd = Currency(
    code: 'USD',
    symbol: '\$',
    name: 'US Dollar',
    locale: 'en_US',
  );

  static const eur = Currency(
    code: 'EUR',
    symbol: '€',
    name: 'Euro',
    locale: 'de_DE',
  );

  static const gbp = Currency(
    code: 'GBP',
    symbol: '£',
    name: 'British Pound',
    locale: 'en_GB',
  );

  static const jpy = Currency(
    code: 'JPY',
    symbol: '¥',
    name: 'Japanese Yen',
    locale: 'ja_JP',
    decimals: 0, // JPY doesn't use decimals
  );

  static const cny = Currency(
    code: 'CNY',
    symbol: '¥',
    name: 'Chinese Yuan',
    locale: 'zh_CN',
  );

  static const aud = Currency(
    code: 'AUD',
    symbol: 'A\$',
    name: 'Australian Dollar',
    locale: 'en_AU',
  );

  static const cad = Currency(
    code: 'CAD',
    symbol: 'C\$',
    name: 'Canadian Dollar',
    locale: 'en_CA',
  );

  static const chf = Currency(
    code: 'CHF',
    symbol: 'Fr',
    name: 'Swiss Franc',
    locale: 'de_CH',
  );

  static const sgd = Currency(
    code: 'SGD',
    symbol: 'S\$',
    name: 'Singapore Dollar',
    locale: 'en_SG',
  );

  static const hkd = Currency(
    code: 'HKD',
    symbol: 'HK\$',
    name: 'Hong Kong Dollar',
    locale: 'zh_HK',
  );

  static const sar = Currency(
    code: 'SAR',
    symbol: 'ر.س',
    name: 'Saudi Riyal',
    locale: 'ar_SA',
  );

  static const qar = Currency(
    code: 'QAR',
    symbol: 'ر.ق',
    name: 'Qatari Riyal',
    locale: 'ar_QA',
  );

  static const omr = Currency(
    code: 'OMR',
    symbol: 'ر.ع.',
    name: 'Omani Rial',
    locale: 'ar_OM',
    decimals: 3, // OMR uses 3 decimals
  );

  static const kwt = Currency(
    code: 'KWD',
    symbol: 'د.ك',
    name: 'Kuwaiti Dinar',
    locale: 'ar_KW',
    decimals: 3, // KWD uses 3 decimals
  );

  /// All available currencies
  static const List<Currency> all = [
    aed, // Default first for UAE users
    inr, // Second for Indian users
    usd,
    eur,
    gbp,
    jpy,
    cny,
    aud,
    cad,
    chf,
    sgd,
    hkd,
    sar,
    qar,
    omr,
    kwt,
  ];

  /// Get currency by code
  static Currency fromCode(String code) {
    return all.firstWhere(
      (currency) => currency.code == code,
      orElse: () => aed, // Default to AED
    );
  }

  /// Get popular currencies (for quick selection)
  static const List<Currency> popular = [aed, inr, usd, eur, gbp];
}
