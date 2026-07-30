import 'dart:convert';

import 'import_draft_save_utils.dart';
import 'menu_import_repository.dart';

enum ImportIssueType {
  missingNameAr,
  missingNameEn,
  missingPrice,
  zeroPrice,
  duplicateDraft,
  duplicateExisting,
  priceConflict,
  categoryMissingName,
  unknownCategory,
}

class ImportIssue {
  const ImportIssue({
    required this.type,
    required this.refId,
    required this.categoryId,
    this.itemId,
    this.label = '',
  });

  final ImportIssueType type;
  final String refId;
  final String categoryId;
  final String? itemId;
  final String label;
}

class ImportReviewSummary {
  const ImportReviewSummary({
    this.totalIssues = 0,
    this.duplicates = 0,
    this.missingPrices = 0,
    this.missingNames = 0,
    this.readyItems = 0,
    this.categoryCount = 0,
    this.itemCount = 0,
    this.issues = const [],
  });

  final int totalIssues;
  final int duplicates;
  final int missingPrices;
  final int missingNames;
  final int readyItems;
  final int categoryCount;
  final int itemCount;
  final List<ImportIssue> issues;
}

ImportReviewSummary buildImportReviewSummary(
  List<ImportReviewCategory> categories,
) {
  final issues = <ImportIssue>[];
  var duplicates = 0;
  var missingPrices = 0;
  var missingNames = 0;
  var readyItems = 0;

  for (final cat in categories) {
    if (cat.isRemoved) continue;

    final catTitle = cat.nameAr.isNotEmpty ? cat.nameAr : cat.nameEn;
    if (cat.nameAr.trim().isEmpty || cat.nameEn.trim().isEmpty) {
      issues.add(
        ImportIssue(
          type: ImportIssueType.categoryMissingName,
          refId: cat.id,
          categoryId: cat.id,
          label: catTitle,
        ),
      );
    }
    if (cat.flags.contains('unknown_category')) {
      issues.add(
        ImportIssue(
          type: ImportIssueType.unknownCategory,
          refId: cat.id,
          categoryId: cat.id,
          label: catTitle,
        ),
      );
    }

    for (final item in cat.items) {
      if (item.isRemoved) continue;
      final label = item.nameAr.isNotEmpty ? item.nameAr : item.nameEn;

      if (item.nameAr.trim().isEmpty) {
        issues.add(
          ImportIssue(
            type: ImportIssueType.missingNameAr,
            refId: item.id,
            categoryId: cat.id,
            itemId: item.id,
            label: label,
          ),
        );
        missingNames++;
      }
      if (item.nameEn.trim().isEmpty) {
        issues.add(
          ImportIssue(
            type: ImportIssueType.missingNameEn,
            refId: item.id,
            categoryId: cat.id,
            itemId: item.id,
            label: label,
          ),
        );
        missingNames++;
      }
      if (item.price == null || !item.price!.isFinite) {
        if (item.variants.isEmpty) {
          issues.add(
            ImportIssue(
              type: ImportIssueType.missingPrice,
              refId: item.id,
              categoryId: cat.id,
              itemId: item.id,
              label: label,
            ),
          );
          missingPrices++;
        }
      } else if (item.price == 0 && item.variants.isEmpty) {
        issues.add(
          ImportIssue(
            type: ImportIssueType.zeroPrice,
            refId: item.id,
            categoryId: cat.id,
            itemId: item.id,
            label: label,
          ),
        );
        missingPrices++;
      }

      for (final variant in item.variants) {
        if (variant.price == null || !variant.price!.isFinite) {
          issues.add(
            ImportIssue(
              type: ImportIssueType.missingPrice,
              refId: variant.id,
              categoryId: cat.id,
              itemId: item.id,
              label: label,
            ),
          );
          missingPrices++;
        }
      }

      final dup = item.duplicateMeta;
      if (dup != null) {
        if (dup.status == 'price_conflict') {
          issues.add(
            ImportIssue(
              type: ImportIssueType.priceConflict,
              refId: item.id,
              categoryId: cat.id,
              itemId: item.id,
              label: label,
            ),
          );
          duplicates++;
        } else if (dup.status == 'exact_duplicate' ||
            dup.status == 'draft_duplicate') {
          issues.add(
            ImportIssue(
              type: dup.status == 'draft_duplicate'
                  ? ImportIssueType.duplicateDraft
                  : ImportIssueType.duplicateExisting,
              refId: item.id,
              categoryId: cat.id,
              itemId: item.id,
              label: label,
            ),
          );
          duplicates++;
        }
      }

      if (item.nameAr.trim().isNotEmpty &&
          item.nameEn.trim().isNotEmpty &&
          !itemHasMissingPrice(item) &&
          (dup == null || dup.resolution != ImportDuplicateResolution.skip)) {
        readyItems++;
      }
    }
  }

  final activeCats = categories.where(
    (c) => !c.isRemoved && c.items.any((i) => !i.isRemoved),
  );
  final itemCount = categories.fold<int>(
    0,
    (sum, c) => sum + c.items.where((i) => !i.isRemoved).length,
  );

  return ImportReviewSummary(
    totalIssues: issues.length,
    duplicates: duplicates,
    missingPrices: missingPrices,
    missingNames: missingNames,
    readyItems: readyItems,
    categoryCount: activeCats.length,
    itemCount: itemCount,
    issues: issues,
  );
}

int categoryIssueScore(ImportReviewCategory cat) {
  var score = 0;
  if (cat.nameAr.trim().isEmpty || cat.nameEn.trim().isEmpty) score += 2;
  if (cat.flags.isNotEmpty) score += 1;
  for (final item in cat.items) {
    if (item.isRemoved) continue;
    if (item.nameAr.trim().isEmpty || item.nameEn.trim().isEmpty) score += 2;
    if (itemHasMissingPrice(item)) score += 3;
    if (item.duplicateMeta != null) score += 2;
  }
  return score;
}

void sortCategoriesByIssues(List<ImportReviewCategory> categories) {
  categories.sort(
    (a, b) => categoryIssueScore(b).compareTo(categoryIssueScore(a)),
  );
}

String? detectCurrencyFromRaw(dynamic raw) {
  dynamic payload = raw;
  if (payload is String) {
    try {
      payload = jsonDecode(payload);
    } catch (_) {
      return null;
    }
  }
  if (payload is! Map) return null;
  final map = Map<String, dynamic>.from(payload);
  final currency = map['currency']?.toString().trim().toUpperCase();
  if (currency != null && currency.isNotEmpty) return currency;
  return null;
}
