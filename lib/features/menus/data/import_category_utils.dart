import 'import_name_utils.dart';
import 'import_snapshot.dart';
import 'menu_import_repository.dart';

MenuSnapshotCategory? findMatchingCategory(
  String nameAr,
  String nameEn,
  List<MenuSnapshotCategory> categories,
) {
  for (final cat in categories) {
    if (menuNamesMatch(nameAr, nameEn, cat.nameAr, cat.nameEn)) {
      return cat;
    }
  }
  return null;
}

/// Merges draft categories that share the same normalized name (e.g. AI duplicates).
List<ImportReviewCategory> consolidateImportCategories(
  List<ImportReviewCategory> categories,
) {
  final groups = <List<ImportReviewCategory>>[];

  for (final cat in categories) {
    var placed = false;
    for (final group in groups) {
      final head = group.first;
      if (menuNamesMatch(
        cat.nameAr,
        cat.nameEn,
        head.nameAr,
        head.nameEn,
      )) {
        group.add(cat);
        placed = true;
        break;
      }
    }
    if (!placed) {
      groups.add([cat]);
    }
  }

  return groups.map((group) {
    if (group.length == 1) return group.first;
    final primary = group.first;
    for (var i = 1; i < group.length; i++) {
      primary.items.addAll(group[i].items);
      if ((primary.imageUrl == null || primary.imageUrl!.isEmpty) &&
          group[i].imageUrl != null &&
          group[i].imageUrl!.isNotEmpty) {
        primary.imageUrl = group[i].imageUrl;
      }
      primary.flags = {...primary.flags, ...group[i].flags}.toList();
    }
    return primary;
  }).toList();
}

String matchedCategoryDisplayName(
  ImportReviewCategory category, {
  required String locale,
}) {
  if (locale == 'ar' && category.nameAr.trim().isNotEmpty) {
    return category.nameAr.trim();
  }
  if (category.nameEn.trim().isNotEmpty) return category.nameEn.trim();
  return category.nameAr.trim();
}

String? snapshotCategoryDisplayName(
  MenuSnapshotCategory category, {
  required String locale,
}) {
  if (locale == 'ar' && category.nameAr.trim().isNotEmpty) {
    return category.nameAr.trim();
  }
  if (category.nameEn.trim().isNotEmpty) return category.nameEn.trim();
  return category.nameAr.trim().isNotEmpty ? category.nameAr.trim() : null;
}
