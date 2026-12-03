import 'package:intl/intl.dart';

/// Formats a monetary amount for display, e.g. `ETB 1,000` or `ETB 99.50`.
///
/// Amounts in the API are decimal numbers; currencies are ISO codes (ETB).
String formatMoney(num amount, String currency) {
  final value = amount.toDouble();
  final hasFraction = (value - value.roundToDouble()).abs() > 0.0001;
  final formatter = NumberFormat.currency(
    locale: 'en_US',
    symbol: '',
    decimalDigits: hasFraction ? 2 : 0,
  );
  final formatted = formatter.format(value).trim();
  return '${currency.toUpperCase()} $formatted';
}

/// Human label for a plan duration: `monthly`, `annual` or `N months`.
String planDurationLabel(int durationMonths) {
  if (durationMonths == 1) return 'monthly';
  if (durationMonths == 12) return 'annual';
  return '$durationMonths months';
}

/// Short suffix used next to a price: `/month`, `/year`, `/3 months`.
String planPriceSuffix(int durationMonths) {
  if (durationMonths == 1) return '/month';
  if (durationMonths == 12) return '/year';
  return '/$durationMonths months';
}
