import 'package:intl/intl.dart';

/// Mirrors web `formatMenuPrice` for owner catalog cards.
String formatMenuPrice(num price, String currency, String locale) {
  final normalized = currency.trim().isEmpty ? 'SAR' : currency.trim();
  final formatter = NumberFormat.decimalPattern(locale == 'ar' ? 'ar' : 'en');
  final amount = formatter.format(price);
  if (locale == 'ar') {
    return '$amount $normalized';
  }
  return '$normalized $amount';
}
