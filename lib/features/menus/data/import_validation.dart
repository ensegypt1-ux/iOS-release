import 'import_draft_save_utils.dart';
import 'import_duplicate_utils.dart';
import 'import_save_plan.dart';
import 'menu_import_repository.dart';

enum SaveBlockingReason { missingPrice, missingNameAr, missingNameEn }

class SaveBlockingError {
  const SaveBlockingError({
    required this.refId,
    required this.type,
    required this.reason,
    this.nameAr = '',
    this.nameEn = '',
  });

  final String refId;
  final String type; // category | item | variant
  final SaveBlockingReason reason;
  final String nameAr;
  final String nameEn;
}

class ImportSaveReadiness {
  const ImportSaveReadiness({
    required this.canSave,
    this.disableReasonKey,
    this.readyCategoriesCount = 0,
    this.readyItemsCount = 0,
    this.blockingErrors = const [],
    this.savablePayloadItems = 0,
    this.savableBulkCategories = 0,
    this.savableExistingItems = 0,
    this.hasUnresolvedConflicts = false,
  });

  final bool canSave;
  final String? disableReasonKey;
  final int readyCategoriesCount;
  final int readyItemsCount;
  final List<SaveBlockingError> blockingErrors;
  final int savablePayloadItems;
  final int savableBulkCategories;
  final int savableExistingItems;
  final bool hasUnresolvedConflicts;
}

List<SaveBlockingError> collectBlockingPriceErrors(
  List<ImportReviewCategory> categories,
) {
  final errors = <SaveBlockingError>[];

  for (final category in categories) {
    if (category.isRemoved) continue;
    for (final item in category.items) {
      if (item.isRemoved) continue;
      if (item.variants.isNotEmpty) {
        for (final variant in item.variants) {
          if (variant.price == null || !variant.price!.isFinite) {
            final label = variant.labelAr?.isNotEmpty == true
                ? variant.labelAr!
                : (variant.labelEn?.isNotEmpty == true
                      ? variant.labelEn!
                      : variant.label);
            errors.add(
              SaveBlockingError(
                refId: variant.id,
                type: 'variant',
                nameAr: joinImportName(item.nameAr, variant.labelAr ?? label),
                nameEn: joinImportName(item.nameEn, variant.labelEn ?? label),
                reason: SaveBlockingReason.missingPrice,
              ),
            );
          }
        }
      } else if (item.price == null || !item.price!.isFinite) {
        errors.add(
          SaveBlockingError(
            refId: item.id,
            type: 'item',
            nameAr: item.nameAr,
            nameEn: item.nameEn,
            reason: SaveBlockingReason.missingPrice,
          ),
        );
      }
    }
  }

  return errors;
}

List<SaveBlockingError> collectBlockingNameErrors(
  List<ImportReviewCategory> categories,
) {
  final errors = <SaveBlockingError>[];

  void pushNameError({
    required String refId,
    required String type,
    required String nameAr,
    required String nameEn,
    required SaveBlockingReason reason,
  }) {
    errors.add(
      SaveBlockingError(
        refId: refId,
        type: type,
        nameAr: nameAr,
        nameEn: nameEn,
        reason: reason,
      ),
    );
  }

  for (final category in categories) {
    if (category.isRemoved) continue;
    if (category.nameAr.trim().isEmpty) {
      pushNameError(
        refId: category.id,
        type: 'category',
        nameAr: category.nameAr,
        nameEn: category.nameEn,
        reason: SaveBlockingReason.missingNameAr,
      );
    }
    if (category.nameEn.trim().isEmpty) {
      pushNameError(
        refId: category.id,
        type: 'category',
        nameAr: category.nameAr,
        nameEn: category.nameEn,
        reason: SaveBlockingReason.missingNameEn,
      );
    }

    for (final item in category.items) {
      if (item.isRemoved) continue;
      if (item.nameAr.trim().isEmpty) {
        pushNameError(
          refId: item.id,
          type: 'item',
          nameAr: item.nameAr,
          nameEn: item.nameEn,
          reason: SaveBlockingReason.missingNameAr,
        );
      }
      if (item.nameEn.trim().isEmpty) {
        pushNameError(
          refId: item.id,
          type: 'item',
          nameAr: item.nameAr,
          nameEn: item.nameEn,
          reason: SaveBlockingReason.missingNameEn,
        );
      }

      for (final variant in item.variants) {
        final vAr = (variant.labelAr ?? variant.label).trim();
        final vEn = (variant.labelEn ?? variant.label).trim();
        if (vAr.isEmpty) {
          pushNameError(
            refId: variant.id,
            type: 'variant',
            nameAr: joinImportName(
              item.nameAr,
              variant.labelAr ?? variant.label,
            ),
            nameEn: joinImportName(
              item.nameEn,
              variant.labelEn ?? variant.label,
            ),
            reason: SaveBlockingReason.missingNameAr,
          );
        }
        if (vEn.isEmpty) {
          pushNameError(
            refId: variant.id,
            type: 'variant',
            nameAr: joinImportName(
              item.nameAr,
              variant.labelAr ?? variant.label,
            ),
            nameEn: joinImportName(
              item.nameEn,
              variant.labelEn ?? variant.label,
            ),
            reason: SaveBlockingReason.missingNameEn,
          );
        }
      }
    }
  }

  return errors;
}

List<SaveBlockingError> collectAllBlockingErrors(
  List<ImportReviewCategory> categories,
) {
  return [
    ...collectBlockingPriceErrors(categories),
    ...collectBlockingNameErrors(categories),
  ];
}

int countReadyImportItems(List<ImportReviewCategory> categories) {
  var count = 0;
  for (final cat in categories) {
    if (cat.isRemoved) continue;
    for (final item in cat.items) {
      if (item.isRemoved) continue;
      if (item.nameAr.trim().isNotEmpty &&
          item.nameEn.trim().isNotEmpty &&
          !itemHasMissingPrice(item)) {
        count++;
      }
    }
  }
  return count;
}

int countReadyImportCategories(List<ImportReviewCategory> categories) {
  return categories
      .where((c) => !c.isRemoved && c.items.any((i) => !i.isRemoved))
      .length;
}

int countSavablePayloadItems(ImportSavePlan plan) {
  var count = 0;
  for (final cat in plan.bulkCategories) {
    final items = cat['items'];
    if (items is List) count += items.length;
  }
  count += plan.existingCategoryItems.length;
  return count;
}

/// Mirrors frontend `canProceedToConfirm` — blocking errors + unresolved conflicts.
ImportSaveReadiness evaluateImportSaveReadiness(
  List<ImportReviewCategory> categories,
) {
  final blockingErrors = collectAllBlockingErrors(categories);
  final unresolvedConflicts = hasUnresolvedDuplicates(categories);
  final plan = buildImportSavePlan(categories);
  final savableItems = countSavablePayloadItems(plan);

  final readyCategories = countReadyImportCategories(categories);
  final readyItems = countReadyImportItems(categories);

  String? disableReasonKey;
  if (savableItems == 0) {
    disableReasonKey = 'importSaveDisabledNoItems';
  } else if (blockingErrors.isNotEmpty) {
    disableReasonKey = 'importSaveDisabledRequiredFields';
  } else if (unresolvedConflicts) {
    disableReasonKey = 'importSaveDisabledReviewIssues';
  }

  final canSave = disableReasonKey == null;

  return ImportSaveReadiness(
    canSave: canSave,
    disableReasonKey: disableReasonKey,
    readyCategoriesCount: readyCategories,
    readyItemsCount: readyItems,
    blockingErrors: blockingErrors,
    savablePayloadItems: savableItems,
    savableBulkCategories: plan.bulkCategories.length,
    savableExistingItems: plan.existingCategoryItems.length,
    hasUnresolvedConflicts: unresolvedConflicts,
  );
}
