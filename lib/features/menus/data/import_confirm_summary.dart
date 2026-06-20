import 'import_currency_utils.dart';
import 'menu_display_name.dart';
import 'import_issue_utils.dart';
import 'import_save_plan.dart';
import 'import_snapshot.dart';
import 'menu_import_repository.dart';

enum ImportConfirmQuality {
  clean,
  duplicates,
  problems,
  mixedCurrency,
}

class ImportDuplicateDetail {
  const ImportDuplicateDetail({
    required this.itemId,
    required this.categoryId,
    required this.itemLabel,
    required this.status,
    this.existingCategoryName,
  });

  final String itemId;
  final String categoryId;
  final String itemLabel;
  final String status;
  final String? existingCategoryName;
}

class ImportConfirmSummary {
  const ImportConfirmSummary({
    required this.categoriesToAdd,
    required this.categoriesMatched,
    required this.itemsToAdd,
    required this.itemsSkipped,
    required this.duplicateCount,
    required this.problemItemCount,
    required this.currencyLabel,
    required this.menuName,
    required this.quality,
    required this.hasCriticalIssues,
    required this.hasDuplicateChoices,
    required this.duplicates,
    this.firstProblemIssue,
    this.firstDuplicateIssue,
    this.currencyWarning = false,
  });

  final int categoriesToAdd;
  final int categoriesMatched;
  final int itemsToAdd;
  final int itemsSkipped;
  final int duplicateCount;
  final int problemItemCount;
  final String currencyLabel;
  final String menuName;
  final ImportConfirmQuality quality;
  final bool hasCriticalIssues;
  final bool hasDuplicateChoices;
  final List<ImportDuplicateDetail> duplicates;
  final ImportIssue? firstProblemIssue;
  final ImportIssue? firstDuplicateIssue;
  final bool currencyWarning;
}

ImportConfirmSummary buildImportConfirmSummary({
  required List<ImportReviewCategory> categories,
  required String menuCurrency,
  required String menuName,
  required String unknownMenuLabel,
  required String locale,
  MenuSnapshot? snapshot,
}) {
  final review = buildImportReviewSummary(categories);
  final plan = buildImportSavePlan(categories);

  var itemsToAdd = plan.existingCategoryItems.length;
  for (final cat in plan.bulkCategories) {
    itemsToAdd += (cat['items'] as List).length;
  }

  var itemsSkipped = 0;
  final problemItemIds = <String>{};
  final duplicateDetails = <ImportDuplicateDetail>[];
  ImportIssue? firstDupIssue;

  for (final cat in categories) {
    if (cat.isRemoved) continue;
    for (final item in cat.items) {
      if (item.isRemoved) {
        itemsSkipped++;
        continue;
      }

      final dup = item.duplicateMeta;
      if (dup != null) {
        String? existingCatName;
        if (dup.existingItemId != null && snapshot != null) {
          existingCatName = _existingCategoryName(
            snapshot: snapshot,
            existingItemId: dup.existingItemId!,
            locale: locale,
          );
        }
        final label = item.nameAr.isNotEmpty ? item.nameAr : item.nameEn;
        duplicateDetails.add(
          ImportDuplicateDetail(
            itemId: item.id,
            categoryId: cat.id,
            itemLabel: label,
            status: dup.status,
            existingCategoryName: existingCatName,
          ),
        );
        firstDupIssue ??= ImportIssue(
          type: dup.status == 'draft_duplicate'
              ? ImportIssueType.duplicateDraft
              : ImportIssueType.duplicateExisting,
          refId: item.id,
          categoryId: cat.id,
          itemId: item.id,
          label: label,
        );
      }

      if (dup?.resolution == ImportDuplicateResolution.skip) {
        itemsSkipped++;
        continue;
      }

      if (item.price == null && item.variants.isEmpty) {
        itemsSkipped++;
        problemItemIds.add(item.id);
        continue;
      }

      if (item.nameAr.trim().isEmpty && item.nameEn.trim().isEmpty) {
        problemItemIds.add(item.id);
      } else if (item.nameAr.trim().isEmpty || item.nameEn.trim().isEmpty) {
        problemItemIds.add(item.id);
      }
      if (item.price != null && item.price! <= 0 && item.variants.isEmpty) {
        problemItemIds.add(item.id);
      }
      if (dup?.status == 'price_conflict' &&
          dup?.resolution == ImportDuplicateResolution.edit) {
        problemItemIds.add(item.id);
      }
    }
  }

  final hasCriticalIssues = review.issues.any(
        (i) =>
            i.type == ImportIssueType.missingPrice ||
            i.type == ImportIssueType.categoryMissingName ||
            i.type == ImportIssueType.priceConflict ||
            (i.type == ImportIssueType.missingNameAr &&
                i.label.trim().isEmpty) ||
            (i.type == ImportIssueType.missingNameEn &&
                i.label.trim().isEmpty),
      ) ||
      itemsToAdd == 0;

  final hasDuplicateChoices = duplicateDetails.isNotEmpty;

  ImportConfirmQuality quality;
  if (hasCriticalIssues || problemItemIds.isNotEmpty) {
    quality = ImportConfirmQuality.problems;
  } else if (hasDuplicateChoices) {
    quality = ImportConfirmQuality.duplicates;
  } else {
    quality = ImportConfirmQuality.clean;
  }

  final currencyLabel = resolveMenuCurrency(menuCurrency);

  ImportIssue? firstProblem;
  for (final issue in review.issues) {
    if (issue.type == ImportIssueType.missingPrice ||
        issue.type == ImportIssueType.missingNameAr ||
        issue.type == ImportIssueType.missingNameEn ||
        issue.type == ImportIssueType.zeroPrice ||
        issue.type == ImportIssueType.priceConflict ||
        issue.type == ImportIssueType.categoryMissingName) {
      firstProblem = issue;
      break;
    }
  }

  final matchedCategoryIds = plan.existingCategoryItems
      .map((e) => e['categoryId'])
      .toSet()
      .length;

  return ImportConfirmSummary(
    categoriesToAdd: plan.bulkCategories.length,
    categoriesMatched: matchedCategoryIds,
    itemsToAdd: itemsToAdd,
    itemsSkipped: itemsSkipped,
    duplicateCount: duplicateDetails.length,
    problemItemCount: problemItemIds.length,
    currencyLabel: currencyLabel,
    menuName: resolveImportTargetMenuLabel(
      menuName: menuName,
      unknownMenuLabel: unknownMenuLabel,
    ),
    quality: quality,
    hasCriticalIssues: hasCriticalIssues,
    hasDuplicateChoices: hasDuplicateChoices,
    duplicates: duplicateDetails,
    firstProblemIssue: firstProblem,
    firstDuplicateIssue: firstDupIssue,
    currencyWarning: false,
  );
}

String? _existingCategoryName({
  required MenuSnapshot snapshot,
  required int existingItemId,
  required String locale,
}) {
  for (final item in snapshot.items) {
    if (item.id != existingItemId) continue;
    for (final cat in snapshot.categories) {
      if (cat.id != item.categoryId) continue;
      final name = locale == 'ar' ? cat.nameAr : cat.nameEn;
      return name.isNotEmpty
          ? name
          : (cat.nameEn.isNotEmpty ? cat.nameEn : cat.nameAr);
    }
  }
  return null;
}

int countSkippedForImport(List<ImportReviewCategory> categories) {
  var skipped = 0;
  for (final cat in categories) {
    for (final item in cat.items) {
      if (item.isRemoved || _isSkippedForCount(item)) skipped++;
    }
  }
  return skipped;
}

bool _isSkippedForCount(ImportReviewItem item) {
  final dup = item.duplicateMeta;
  if (dup?.resolution == ImportDuplicateResolution.skip) return true;
  if (dup?.status == 'exact_duplicate' &&
      dup?.resolution != ImportDuplicateResolution.keep) {
    return true;
  }
  return false;
}
