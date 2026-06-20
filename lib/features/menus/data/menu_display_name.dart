import '../../../shared/models/menu.dart';

final _internalMenuIdLabel = RegExp(r'^#\d+$');

String menuDisplayName(MenuModel menu, String locale) {
  final ar = menu.nameAr.trim();
  final en = menu.nameEn.trim();
  if (locale == 'ar') {
    if (ar.isNotEmpty) return ar;
    if (en.isNotEmpty) return en;
  } else {
    if (en.isNotEmpty) return en;
    if (ar.isNotEmpty) return ar;
  }
  return '';
}

String resolveImportTargetMenuLabel({
  required String menuName,
  required String unknownMenuLabel,
}) {
  final trimmed = menuName.trim();
  if (trimmed.isEmpty || _internalMenuIdLabel.hasMatch(trimmed)) {
    return unknownMenuLabel;
  }
  return trimmed;
}
