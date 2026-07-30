import 'package:intl/intl.dart';

import '../../../core/utils/price_format.dart';

String getAnalyticsItemName(Map<String, dynamic> item, String locale) {
  final name = item['name']?.toString();
  final nameAr = item['nameAr']?.toString();
  final nameEn = item['nameEn']?.toString();
  if (locale == 'ar') {
    return nameAr ?? nameEn ?? name ?? '—';
  }
  return nameEn ?? nameAr ?? name ?? '—';
}

String formatMenuChartDate(String dateStr, String locale) {
  final parsed = DateTime.tryParse(dateStr);
  if (parsed == null) return dateStr;
  return DateFormat.MMMd(locale == 'ar' ? 'ar' : 'en').format(parsed.toLocal());
}

String resolveMenuCurrency({String? summaryCurrency, String? menuCurrency}) {
  final fromSummary = summaryCurrency?.trim();
  if (fromSummary != null && fromSummary.isNotEmpty) return fromSummary;

  final fromMenu = menuCurrency?.trim();
  if (fromMenu != null && fromMenu.isNotEmpty) return fromMenu;

  return 'SAR';
}

String formatMenuCurrency(num amount, String currency, String locale) {
  return formatMenuPrice(
    amount,
    resolveMenuCurrency(menuCurrency: currency),
    locale,
  );
}

String formatLocaleNumber(num value, String locale) {
  return NumberFormat.decimalPattern(
    locale == 'ar' ? 'ar' : 'en',
  ).format(value);
}

String formatChangePercent(num value) {
  if (value > 0) return '+$value%';
  if (value < 0) return '$value%';
  return '0%';
}
