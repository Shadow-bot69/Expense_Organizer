class CurrencyOption {
  final String code;
  final String name;
  final String symbol;

  const CurrencyOption({
    required this.code,
    required this.name,
    required this.symbol,
  });

  String get displayName => '$code - $name ($symbol)';
}

class CurrencyFormatter {
  static const List<CurrencyOption> currencies = [
    CurrencyOption(code: 'NPR', name: 'Nepalese Rupee', symbol: 'Rs.'),
    CurrencyOption(code: 'USD', name: 'US Dollar', symbol: r'$'),
    CurrencyOption(code: 'INR', name: 'Indian Rupee', symbol: '₹'),
    CurrencyOption(code: 'GBP', name: 'British Pound', symbol: '£'),
    CurrencyOption(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyOption(code: 'AUD', name: 'Australian Dollar', symbol: 'A\$'),
    CurrencyOption(code: 'CAD', name: 'Canadian Dollar', symbol: 'C\$'),
    CurrencyOption(code: 'JPY', name: 'Japanese Yen', symbol: '¥'),
  ];

  static CurrencyOption optionFor(String code) {
    return currencies.firstWhere(
      (currency) => currency.code == code,
      orElse: () => currencies.first,
    );
  }

  static String symbolFor(String code) => optionFor(code).symbol;

  static String format(double amount, String currencyCode) {
    return '${symbolFor(currencyCode)} ${amount.toStringAsFixed(0)}';
  }
}
