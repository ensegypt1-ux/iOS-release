import 'import_category_utils.dart';
import 'import_draft_save_utils.dart';
import 'import_name_utils.dart';
import 'import_snapshot.dart';
import 'menu_import_repository.dart';

enum _ItemMatchKind { none, exact, priceConflict }

class _ItemMatch {
  const _ItemMatch(this.kind, {this.existing});

  final _ItemMatchKind kind;
  final MenuSnapshotItem? existing;
}

_ItemMatch _findMatchingItemInCategory({
  required String nameAr,
  required String nameEn,
  required double price,
  required int categoryId,
  required List<MenuSnapshotItem> items,
}) {
  for (final existing in items) {
    if (existing.categoryId != categoryId) continue;
    if (!menuNamesMatch(nameAr, nameEn, existing.nameAr, existing.nameEn)) {
      continue;
    }
    if (pricesMatch(price, existing.price)) {
      return _ItemMatch(_ItemMatchKind.exact, existing: existing);
    }
    return _ItemMatch(_ItemMatchKind.priceConflict, existing: existing);
  }
  return const _ItemMatch(_ItemMatchKind.none);
}

void _applyVariantDuplicateMeta(
  ImportReviewVariant variant,
  _ItemMatch match,
) {
  if (match.kind == _ItemMatchKind.none) {
    variant.duplicateMeta = null;
    return;
  }
  if (match.kind == _ItemMatchKind.exact) {
    variant.duplicateMeta = ImportDuplicateMeta(
      status: 'exact_duplicate',
      existingItemId: match.existing!.id,
      existingPrice: match.existing!.price,
      resolution: ImportDuplicateResolution.skip,
    );
    return;
  }
  variant.duplicateMeta = ImportDuplicateMeta(
    status: 'price_conflict',
    existingItemId: match.existing!.id,
    existingPrice: match.existing!.price,
    resolution: ImportDuplicateResolution.edit,
  );
}

void _applyItemDuplicateMeta(
  ImportReviewItem item,
  _ItemMatch match,
) {
  if (match.kind == _ItemMatchKind.none) {
    item.duplicateMeta = null;
    return;
  }
  if (match.kind == _ItemMatchKind.exact) {
    item.duplicateMeta = ImportDuplicateMeta(
      status: 'exact_duplicate',
      existingItemId: match.existing!.id,
      existingPrice: match.existing!.price,
      resolution: ImportDuplicateResolution.skip,
    );
    return;
  }
  item.duplicateMeta = ImportDuplicateMeta(
    status: 'price_conflict',
    existingItemId: match.existing!.id,
    existingPrice: match.existing!.price,
    resolution: ImportDuplicateResolution.edit,
  );
}

void _annotateItemAgainstSnapshot({
  required ImportReviewItem item,
  required int? matchedCategoryId,
  required MenuSnapshot snapshot,
}) {
  if (matchedCategoryId == null) return;

  if (item.variants.isNotEmpty) {
    for (final variant in item.variants) {
      variant.duplicateMeta = null;
      final label = variant.labelAr?.trim().isNotEmpty == true
          ? variant.labelAr!
          : (variant.labelEn?.trim().isNotEmpty == true
              ? variant.labelEn!
              : variant.label);
      final price = variant.price;
      if (price == null || !price.isFinite) continue;

      final nameAr = joinImportName(item.nameAr, variant.labelAr ?? label);
      final nameEn = joinImportName(item.nameEn, variant.labelEn ?? label);
      final match = _findMatchingItemInCategory(
        nameAr: nameAr,
        nameEn: nameEn,
        price: price,
        categoryId: matchedCategoryId,
        items: snapshot.items,
      );
      _applyVariantDuplicateMeta(variant, match);
    }

    final variants = item.variants;
    final hasConflict = variants.any(
      (v) => v.duplicateMeta?.status == 'price_conflict',
    );
    final hasExact = variants.any(
      (v) => v.duplicateMeta?.status == 'exact_duplicate',
    );
    if (hasConflict) {
      final conflict = variants
          .firstWhere((v) => v.duplicateMeta?.status == 'price_conflict');
      item.duplicateMeta = conflict.duplicateMeta;
    } else if (hasExact) {
      final exact = variants
          .firstWhere((v) => v.duplicateMeta?.status == 'exact_duplicate');
      item.duplicateMeta = exact.duplicateMeta;
    } else {
      item.duplicateMeta = null;
    }
    return;
  }

  final price = item.price;
  if (price == null || !price.isFinite) return;

  final match = _findMatchingItemInCategory(
    nameAr: item.nameAr,
    nameEn: item.nameEn,
    price: price,
    categoryId: matchedCategoryId,
    items: snapshot.items,
  );
  _applyItemDuplicateMeta(item, match);
}

void _annotateDraftItemDuplicates(List<ImportReviewCategory> categories) {
  final flat = <({ImportReviewItem item, String categoryId})>[];
  for (final cat in categories) {
    if (cat.isRemoved) continue;
    for (final item in cat.items) {
      if (!item.isRemoved) {
        flat.add((item: item, categoryId: cat.id));
      }
    }
  }

  for (var i = 0; i < flat.length; i++) {
    for (var j = i + 1; j < flat.length; j++) {
      final a = flat[i];
      final b = flat[j];
      if (a.categoryId != b.categoryId) continue;
      if (!menuNamesMatch(
        a.item.nameAr,
        a.item.nameEn,
        b.item.nameAr,
        b.item.nameEn,
      )) {
        continue;
      }
      final priceA = a.item.price;
      final priceB = b.item.price;
      if (priceA != null &&
          priceB != null &&
          !pricesMatch(priceA, priceB)) {
        a.item.duplicateMeta ??= ImportDuplicateMeta(
          status: 'price_conflict',
          resolution: ImportDuplicateResolution.edit,
        );
        b.item.duplicateMeta ??= ImportDuplicateMeta(
          status: 'price_conflict',
          resolution: ImportDuplicateResolution.edit,
        );
      } else {
        a.item.duplicateMeta ??= ImportDuplicateMeta(
          status: 'draft_duplicate',
          resolution: ImportDuplicateResolution.skip,
        );
        b.item.duplicateMeta ??= ImportDuplicateMeta(
          status: 'draft_duplicate',
          resolution: ImportDuplicateResolution.skip,
        );
      }
    }
  }
}

/// Mirrors frontend `annotateDraftWithSnapshot` + draft dedupe.
void annotateImportDuplicates({
  required List<ImportReviewCategory> categories,
  MenuSnapshot? snapshot,
}) {
  for (final cat in categories) {
    cat.matchedCategoryId = null;
    for (final item in cat.items) {
      item.duplicateMeta = null;
      for (final variant in item.variants) {
        variant.duplicateMeta = null;
      }
    }
  }

  _annotateDraftItemDuplicates(categories);

  if (snapshot == null) return;

  for (final cat in categories) {
    if (cat.isRemoved) continue;

    final matched = findMatchingCategory(
      cat.nameAr,
      cat.nameEn,
      snapshot.categories,
    );
    cat.matchedCategoryId = matched?.id;

    for (final item in cat.items) {
      if (item.isRemoved) continue;
      _annotateItemAgainstSnapshot(
        item: item,
        matchedCategoryId: cat.matchedCategoryId,
        snapshot: snapshot,
      );
    }
  }
}

bool hasUnresolvedDuplicates(List<ImportReviewCategory> categories) {
  for (final cat in categories) {
    for (final item in cat.items) {
      if (item.isRemoved) continue;
      final dup = item.duplicateMeta;
      if (dup == null) continue;
      if (dup.status == 'price_conflict' &&
          dup.resolution == ImportDuplicateResolution.edit) {
        return true;
      }
      for (final variant in item.variants) {
        final vDup = variant.duplicateMeta;
        if (vDup?.status == 'price_conflict' &&
            vDup?.resolution == ImportDuplicateResolution.edit) {
          return true;
        }
      }
    }
  }
  return false;
}

int countMatchedCategories(List<ImportReviewCategory> categories) {
  var count = 0;
  for (final cat in categories) {
    if (cat.isRemoved) continue;
    if (cat.matchedCategoryId != null) count++;
  }
  return count;
}

int countNewCategories(List<ImportReviewCategory> categories) {
  var count = 0;
  for (final cat in categories) {
    if (cat.isRemoved) continue;
    if (cat.matchedCategoryId != null) continue;
    final hasItems = cat.items.any((i) => !i.isRemoved);
    if (hasItems) count++;
  }
  return count;
}

void applyDuplicateBulkAction(
  List<ImportReviewCategory> categories,
  ImportDuplicateResolution resolution,
) {
  for (final cat in categories) {
    for (final item in cat.items) {
      if (item.isRemoved) continue;
      final dup = item.duplicateMeta;
      if (dup != null) {
        dup.resolution = resolution;
        if (resolution == ImportDuplicateResolution.skip) {
          item.isRemoved = true;
        }
      }
      for (final variant in item.variants) {
        final vDup = variant.duplicateMeta;
        if (vDup == null) continue;
        vDup.resolution = resolution;
        if (resolution == ImportDuplicateResolution.skip) {
          item.isRemoved = true;
        }
      }
    }
  }
}

int countSkippedDuplicates(List<ImportReviewCategory> categories) {
  var count = 0;
  for (final cat in categories) {
    for (final item in cat.items) {
      if (_isSkippedItem(item)) count++;
    }
  }
  return count;
}

bool _isSkippedItem(ImportReviewItem item) {
  if (item.isRemoved) return true;
  final dup = item.duplicateMeta;
  if (dup?.resolution == ImportDuplicateResolution.skip) return true;
  if (dup?.status == 'exact_duplicate' &&
      dup?.resolution != ImportDuplicateResolution.keep) {
    return true;
  }
  if (item.variants.isNotEmpty) {
    final activeVariants = item.variants.where((v) {
      final vDup = v.duplicateMeta;
      if (vDup?.resolution == ImportDuplicateResolution.skip) return false;
      if (vDup?.status == 'exact_duplicate' &&
          vDup?.resolution != ImportDuplicateResolution.keep) {
        return false;
      }
      return true;
    });
    return activeVariants.isEmpty;
  }
  return false;
}
