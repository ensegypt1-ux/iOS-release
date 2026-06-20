import 'menu_import_repository.dart';

const kVariantNameSep = ' - ';

class ExpandedSaveItem {
  ExpandedSaveItem({
    required this.refId,
    required this.sourceItemRefId,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.isAvailable,
    this.descriptionAr,
    this.descriptionEn,
    this.imageUrl,
    this.duplicateMeta,
  });

  final String refId;
  final String sourceItemRefId;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final double price;
  final bool isAvailable;
  final String? imageUrl;
  final ImportDuplicateMeta? duplicateMeta;
}

String joinImportName(String base, String variantLabel) {
  final label = variantLabel.trim();
  if (label.isEmpty) return base.trim();
  if (base.trim().isEmpty) return label;
  return '${base.trim()}$kVariantNameSep$label';
}

List<ExpandedSaveItem> expandItemForSave(ImportReviewItem item) {
  if (item.variants.isNotEmpty) {
    return item.variants.map((variant) {
      final label = variant.labelAr?.isNotEmpty == true
          ? variant.labelAr!
          : (variant.labelEn?.isNotEmpty == true
              ? variant.labelEn!
              : variant.label);
      return ExpandedSaveItem(
        refId: variant.id,
        sourceItemRefId: item.id,
        nameAr: joinImportName(item.nameAr, variant.labelAr ?? label),
        nameEn: joinImportName(item.nameEn, variant.labelEn ?? label),
        descriptionAr: item.descriptionAr,
        descriptionEn: item.descriptionEn,
        price: variant.price ?? 0,
        isAvailable: item.isAvailable,
        imageUrl: item.imageUrl,
        duplicateMeta: variant.duplicateMeta ?? item.duplicateMeta,
      );
    }).toList();
  }

  return [
    ExpandedSaveItem(
      refId: item.id,
      sourceItemRefId: item.id,
      nameAr: item.nameAr,
      nameEn: item.nameEn,
      descriptionAr: item.descriptionAr,
      descriptionEn: item.descriptionEn,
      price: item.price ?? 0,
      isAvailable: item.isAvailable,
      imageUrl: item.imageUrl,
      duplicateMeta: item.duplicateMeta,
    ),
  ];
}

bool shouldIncludeSaveItem(ExpandedSaveItem saveItem) {
  final meta = saveItem.duplicateMeta;
  if (meta?.resolution == ImportDuplicateResolution.skip) return false;
  if (meta?.status == 'exact_duplicate' &&
      meta?.resolution != ImportDuplicateResolution.keep) {
    return false;
  }
  if (meta?.status == 'draft_duplicate' &&
      meta?.resolution != ImportDuplicateResolution.keep) {
    return false;
  }
  return true;
}

String? itemDisplayPrice(ImportReviewItem item) {
  if (item.variants.isNotEmpty) {
    final prices = item.variants
        .map((v) => v.price)
        .whereType<double>()
        .where((p) => p.isFinite)
        .toList();
    if (prices.isEmpty) return null;
    if (prices.length == 1) return prices.first.toStringAsFixed(1);
    prices.sort();
    if (prices.first == prices.last) {
      return prices.first.toStringAsFixed(1);
    }
    return '${prices.first.toStringAsFixed(0)}–${prices.last.toStringAsFixed(0)}';
  }
  return item.price?.toStringAsFixed(1);
}

bool itemHasMissingPrice(ImportReviewItem item) {
  if (item.variants.isNotEmpty) {
    return item.variants.any((v) => v.price == null || !v.price!.isFinite);
  }
  return item.price == null || !item.price!.isFinite;
}

ImportReviewVariant createEmptyVariant(String itemId, int index) {
  return ImportReviewVariant(
    id: '$itemId-v-$index',
    label: '',
    price: null,
  );
}

ImportReviewItem createEmptyItem(String categoryId, int index) {
  return ImportReviewItem(
    id: '$categoryId-item-$index',
    nameAr: '',
    nameEn: '',
    price: null,
    isAvailable: true,
  );
}

int nextImportItemIndex(ImportReviewCategory cat) {
  var max = -1;
  for (final item in cat.items) {
    final match = RegExp(r'-item-(\d+)$').firstMatch(item.id);
    if (match != null) {
      final n = int.tryParse(match.group(1)!);
      if (n != null && n > max) max = n;
    }
  }
  return max + 1;
}
