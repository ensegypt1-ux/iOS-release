/// Builds a Pexels search query from bilingual entity names using app locale.
String resolveImageSearchQuery({
  required String locale,
  required String nameAr,
  required String nameEn,
}) {
  final ar = nameAr.trim();
  final en = nameEn.trim();

  if (locale == 'ar') {
    if (ar.isNotEmpty) return ar;
    if (en.isNotEmpty) return en;
  } else {
    if (en.isNotEmpty) return en;
    if (ar.isNotEmpty) return ar;
  }

  return '';
}
