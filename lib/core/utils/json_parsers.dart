/// Safe JSON coercions for API values that may arrive as String or num.
int parseIntSafe(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

double? parseDoubleSafe(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

bool parseBoolSafe(dynamic value, {bool defaultValue = true}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final s = value?.toString().trim().toLowerCase();
  if (s == 'true' || s == '1') return true;
  if (s == 'false' || s == '0') return false;
  return defaultValue;
}

const _monthNames = <String, int>{
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// Parses ISO-8601 and JS `Date.toString()` values (e.g. audit `createdAt`
/// from SQL/Express: `Sun Jul 19 2026 17:40:33 GMT+0000 (Coordinated Universal Time)`).
DateTime? parseFlexibleDateTime(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) {
    return raw.isUtc ? raw.toLocal() : raw;
  }

  final text = raw.toString().trim();
  if (text.isEmpty) return null;

  final iso = DateTime.tryParse(text);
  if (iso != null) return iso.toLocal();

  // Drop trailing parenthetical zone name: " (Coordinated Universal Time)"
  final cleaned = text.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();

  final js = RegExp(
    r'^(?:\w{3}\s+)?(\w{3})\s+(\d{1,2})\s+(\d{4})\s+(\d{2}):(\d{2}):(\d{2})\s+GMT([+-])(\d{2})(\d{2})$',
    caseSensitive: false,
  ).firstMatch(cleaned);
  if (js == null) return null;

  final month = _monthNames[js.group(1)!.toLowerCase()];
  if (month == null) return null;

  final day = int.tryParse(js.group(2)!);
  final year = int.tryParse(js.group(3)!);
  final hour = int.tryParse(js.group(4)!);
  final minute = int.tryParse(js.group(5)!);
  final second = int.tryParse(js.group(6)!);
  final offH = int.tryParse(js.group(8)!);
  final offM = int.tryParse(js.group(9)!);
  if (day == null ||
      year == null ||
      hour == null ||
      minute == null ||
      second == null ||
      offH == null ||
      offM == null) {
    return null;
  }

  final sign = js.group(7) == '-' ? -1 : 1;
  final offset = Duration(hours: sign * offH, minutes: sign * offM);
  // Wall clock in the string is offset from UTC → convert to true UTC then local.
  return DateTime.utc(year, month, day, hour, minute, second)
      .subtract(offset)
      .toLocal();
}

/// Normalizes flexible API dates to ISO-8601 UTC for stable sorting/display.
String normalizeActivityDateTime(Object? raw) {
  final parsed = parseFlexibleDateTime(raw);
  if (parsed != null) return parsed.toUtc().toIso8601String();
  return raw?.toString().trim() ?? '';
}
