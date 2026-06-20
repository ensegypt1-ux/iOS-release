import 'import_draft_save_utils.dart';
import 'menu_import_repository.dart';

class ImportSavePlan {
  const ImportSavePlan({
    required this.bulkCategories,
    required this.existingCategoryItems,
  });

  /// New categories sent to bulk import (always creates categories + items).
  final List<Map<String, dynamic>> bulkCategories;

  /// Items added to existing categories via `POST /items`.
  final List<Map<String, dynamic>> existingCategoryItems;
}

Map<String, dynamic> buildImportItemPayload(ExpandedSaveItem saveItem) {
  final descriptionAr = saveItem.descriptionAr?.trim();
  final descriptionEn = saveItem.descriptionEn?.trim();
  return {
    'nameAr': saveItem.nameAr.trim().isEmpty
        ? saveItem.nameEn.trim()
        : saveItem.nameAr.trim(),
    'nameEn': saveItem.nameEn.trim().isEmpty
        ? saveItem.nameAr.trim()
        : saveItem.nameEn.trim(),
    'price': saveItem.price,
    'isAvailable': saveItem.isAvailable,
    if (descriptionAr != null && descriptionAr.isNotEmpty)
      'descriptionAr': descriptionAr,
    if (descriptionEn != null && descriptionEn.isNotEmpty)
      'descriptionEn': descriptionEn,
    if (saveItem.imageUrl != null && saveItem.imageUrl!.isNotEmpty)
      'image': saveItem.imageUrl,
  };
}

List<Map<String, dynamic>> collectCategoryItemPayloads(ImportReviewCategory cat) {
  final items = <Map<String, dynamic>>[];
  for (final item in cat.items) {
    if (item.isRemoved) continue;
    for (final saveItem in expandItemForSave(item)) {
      if (!saveItem.price.isFinite || saveItem.price <= 0) continue;
      if (!shouldIncludeSaveItem(saveItem)) continue;
      items.add({
        'id': saveItem.refId,
        ...buildImportItemPayload(saveItem),
        if (saveItem.imageUrl != null && saveItem.imageUrl!.isNotEmpty)
          'imageUrl': saveItem.imageUrl,
      });
    }
  }
  return items;
}

ImportSavePlan buildImportSavePlan(List<ImportReviewCategory> categories) {
  final bulk = <Map<String, dynamic>>[];
  final existingItems = <Map<String, dynamic>>[];

  for (final cat in categories) {
    if (cat.isRemoved) continue;
    final itemPayloads = collectCategoryItemPayloads(cat);
    if (itemPayloads.isEmpty) continue;

    if (cat.matchedCategoryId != null) {
      for (final item in itemPayloads) {
        existingItems.add({
          'categoryId': cat.matchedCategoryId,
          ...item,
        });
      }
    } else {
      bulk.add({
        'id': cat.id,
        'nameAr': cat.nameAr.trim().isEmpty ? cat.nameEn : cat.nameAr,
        'nameEn': cat.nameEn.trim().isEmpty ? cat.nameAr : cat.nameEn,
        if (cat.imageUrl != null && cat.imageUrl!.isNotEmpty) ...{
          'imageUrl': cat.imageUrl,
          'image': cat.imageUrl,
        },
        'items': itemPayloads,
      });
    }
  }

  return ImportSavePlan(
    bulkCategories: bulk,
    existingCategoryItems: existingItems,
  );
}

/// Legacy bulk payload — only categories that will create new DB rows.
List<Map<String, dynamic>> buildBulkPayload(List<ImportReviewCategory> categories) {
  return buildImportSavePlan(categories).bulkCategories;
}
