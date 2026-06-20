/// Supported menu currencies — matches create menu / settings dropdowns.
const kMenuCurrencies = ['EGP', 'SAR', 'AED', 'USD'];

/// Frontend fallback when menu currency is missing (`MenuImportWizard.tsx`).
const kDefaultMenuCurrency = 'EGP';

String resolveMenuCurrency(String? raw) {
  final value = raw?.trim().toUpperCase() ?? '';
  if (value.isNotEmpty && kMenuCurrencies.contains(value)) return value;
  return kDefaultMenuCurrency;
}

/// Parse OCR/AI currency hint only — never used as default selection.
String? normalizeDetectedCurrency(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final upper = raw.trim().toUpperCase();
  if (kMenuCurrencies.contains(upper)) return upper;

  final aliases = <String, String>{
    'LE': 'EGP',
    'ج.م': 'EGP',
    'L.E': 'EGP',
    'ريال': 'SAR',
    'ر.س': 'SAR',
    'درهم': 'AED',
    'د.إ': 'AED',
    r'$': 'USD',
    'US\$': 'USD',
  };
  for (final entry in aliases.entries) {
    if (upper.contains(entry.key)) return entry.value;
  }
  return null;
}

bool hasDetectedCurrencyMismatch({
  required String menuCurrency,
  required String? detectedCurrency,
}) {
  final detected = normalizeDetectedCurrency(detectedCurrency);
  if (detected == null) return false;
  return resolveMenuCurrency(menuCurrency) != detected;
}
