// Mirrors ens-menu-main/src/lib/menuImport/normalizeMenuName.ts

String normalizeMenuName(String name) {
  return name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r'[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool menuNamesMatch(String aAr, String aEn, String bAr, String bEn) {
  final pairs = [
    [normalizeMenuName(aAr), normalizeMenuName(bAr)],
    [normalizeMenuName(aEn), normalizeMenuName(bEn)],
    [normalizeMenuName(aAr), normalizeMenuName(bEn)],
    [normalizeMenuName(aEn), normalizeMenuName(bAr)],
  ];
  for (final pair in pairs) {
    if (pair[0].isNotEmpty && pair[1].isNotEmpty && pair[0] == pair[1]) {
      return true;
    }
  }
  return false;
}

bool pricesMatch(double a, double b) => (a - b).abs() < 0.01;
