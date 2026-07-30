import 'package:flutter/material.dart';

/// Single currency option for menu create / settings / import.
class MenuCurrency {
  const MenuCurrency({
    required this.code,
    required this.nameEn,
    required this.nameAr,
    this.symbol,
  });

  final String code;
  final String nameEn;
  final String nameAr;
  final String? symbol;

  String localizedName(String locale) =>
      locale == 'ar' ? nameAr : nameEn;
}

/// Supported menu currencies — mirrors Web `CurrencySelector.tsx` catalog + order.
const kMenuCurrencyCatalog = <MenuCurrency>[
  MenuCurrency(
    code: 'AED',
    nameEn: 'UAE Dirham',
    nameAr: 'درهم إماراتي',
    symbol: 'د.إ',
  ),
  MenuCurrency(
    code: 'SAR',
    nameEn: 'Saudi Riyal',
    nameAr: 'ريال سعودي',
    symbol: 'ر.س',
  ),
  MenuCurrency(
    code: 'EGP',
    nameEn: 'Egyptian Pound',
    nameAr: 'جنيه مصري',
    symbol: 'ج.م',
  ),
  MenuCurrency(
    code: 'USD',
    nameEn: 'US Dollar',
    nameAr: 'دولار أمريكي',
    symbol: r'$',
  ),
  MenuCurrency(
    code: 'EUR',
    nameEn: 'Euro',
    nameAr: 'يورو',
    symbol: '€',
  ),
  MenuCurrency(
    code: 'GBP',
    nameEn: 'British Pound',
    nameAr: 'جنيه إسترليني',
    symbol: '£',
  ),
  MenuCurrency(
    code: 'KWD',
    nameEn: 'Kuwaiti Dinar',
    nameAr: 'دينار كويتي',
    symbol: 'د.ك',
  ),
  MenuCurrency(
    code: 'QAR',
    nameEn: 'Qatari Riyal',
    nameAr: 'ريال قطري',
    symbol: 'ر.ق',
  ),
  MenuCurrency(
    code: 'BHD',
    nameEn: 'Bahraini Dinar',
    nameAr: 'دينار بحريني',
    symbol: 'د.ب',
  ),
  MenuCurrency(
    code: 'OMR',
    nameEn: 'Omani Rial',
    nameAr: 'ريال عماني',
    symbol: 'ر.ع',
  ),
  MenuCurrency(
    code: 'JOD',
    nameEn: 'Jordanian Dinar',
    nameAr: 'دينار أردني',
    symbol: 'د.أ',
  ),
  MenuCurrency(
    code: 'LBP',
    nameEn: 'Lebanese Pound',
    nameAr: 'ليرة لبنانية',
    symbol: 'ل.ل',
  ),
  MenuCurrency(
    code: 'MAD',
    nameEn: 'Moroccan Dirham',
    nameAr: 'درهم مغربي',
    symbol: 'د.م',
  ),
  MenuCurrency(
    code: 'TND',
    nameEn: 'Tunisian Dinar',
    nameAr: 'دينار تونسي',
    symbol: 'د.ت',
  ),
  MenuCurrency(
    code: 'LYD',
    nameEn: 'Libyan Dinar',
    nameAr: 'دينار ليبي',
    symbol: 'د.ل',
  ),
  MenuCurrency(
    code: 'IQD',
    nameEn: 'Iraqi Dinar',
    nameAr: 'دينار عراقي',
    symbol: 'ع.د',
  ),
  MenuCurrency(
    code: 'TRY',
    nameEn: 'Turkish Lira',
    nameAr: 'ليرة تركية',
    symbol: '₺',
  ),
  MenuCurrency(
    code: 'INR',
    nameEn: 'Indian Rupee',
    nameAr: 'روبية هندية',
    symbol: '₹',
  ),
  MenuCurrency(
    code: 'PKR',
    nameEn: 'Pakistani Rupee',
    nameAr: 'روبية باكستانية',
    symbol: '₨',
  ),
];

/// ISO codes from [kMenuCurrencyCatalog] — kept for callers that need codes only.
List<String> get kMenuCurrencies =>
    kMenuCurrencyCatalog.map((c) => c.code).toList(growable: false);

/// Shared Flutter default when currency is missing or unknown.
const kDefaultMenuCurrency = 'EGP';

MenuCurrency? findMenuCurrency(String? code) {
  final normalized = code?.trim().toUpperCase() ?? '';
  if (normalized.isEmpty) return null;
  for (final c in kMenuCurrencyCatalog) {
    if (c.code == normalized) return c;
  }
  return null;
}

bool isKnownMenuCurrency(String? code) => findMenuCurrency(code) != null;

/// Resolves to a catalog code; unknown/empty → [kDefaultMenuCurrency].
String resolveMenuCurrency(String? raw) {
  final known = findMenuCurrency(raw);
  if (known != null) return known.code;
  return kDefaultMenuCurrency;
}

/// Value for dropdown binding.
///
/// Known codes are returned as-is. Empty → default. Unknown (e.g. EUR from Web)
/// is returned uppercased so an extra list item can keep selection crash-free.
String menuCurrencyDropdownValue(String? raw) {
  final value = raw?.trim().toUpperCase() ?? '';
  if (value.isEmpty) return kDefaultMenuCurrency;
  if (isKnownMenuCurrency(value)) return value;
  return value;
}

/// Widget label for dropdown items / selected value.
/// Format: `جنيه مصري (EGP)` with ISO code forced LTR for Arabic RTL.
Widget menuCurrencyLabelWidget(String code, String locale) {
  final known = findMenuCurrency(code);
  final name = known?.localizedName(locale) ?? code.trim().toUpperCase();
  final iso = known?.code ?? code.trim().toUpperCase();

  return Text.rich(
    TextSpan(
      children: [
        TextSpan(text: '$name ('),
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(iso),
          ),
        ),
        const TextSpan(text: ')'),
      ],
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

List<DropdownMenuItem<String>> buildMenuCurrencyDropdownItems({
  required String locale,
  String? currentValue,
}) {
  final items = <DropdownMenuItem<String>>[
    for (final c in kMenuCurrencyCatalog)
      DropdownMenuItem<String>(
        value: c.code,
        child: menuCurrencyLabelWidget(c.code, locale),
      ),
  ];

  final extra = currentValue?.trim().toUpperCase() ?? '';
  if (extra.isNotEmpty && !isKnownMenuCurrency(extra)) {
    items.insert(
      0,
      DropdownMenuItem<String>(
        value: extra,
        child: menuCurrencyLabelWidget(extra, locale),
      ),
    );
  }
  return items;
}

/// Parse OCR/AI currency hint only — never used as default selection.
String? normalizeDetectedCurrency(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final upper = raw.trim().toUpperCase();
  if (isKnownMenuCurrency(upper)) return upper;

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
