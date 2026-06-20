import 'package:uuid/uuid.dart';

import '../../../shared/models/menu_item.dart';

enum ItemPriceMode { single, multiple }

class ItemSizeRow {
  ItemSizeRow({
    required this.id,
    this.nameAr = '',
    this.nameEn = '',
    this.price = '',
  });

  final String id;
  String nameAr;
  String nameEn;
  String price;

  static ItemSizeRow create() => ItemSizeRow(id: const Uuid().v4());

  MenuItemSizeOption? toOption() {
    final ar = nameAr.trim();
    final en = nameEn.trim();
    final parsed = double.tryParse(price.trim());
    if (ar.isEmpty || en.isEmpty || parsed == null || parsed < 0) return null;
    return MenuItemSizeOption(nameAr: ar, nameEn: en, price: parsed);
  }
}

class ItemVariantRow {
  ItemVariantRow({
    required this.id,
    this.labelAr = '',
    this.labelEn = '',
    this.price = '',
  });

  final String id;
  String labelAr;
  String labelEn;
  String price;

  static ItemVariantRow create() => ItemVariantRow(id: const Uuid().v4());

  MenuItemVariantOption? toOption() {
    final ar = labelAr.trim();
    final en = labelEn.trim();
    final parsed = double.tryParse(price.trim());
    if (ar.isEmpty || en.isEmpty || parsed == null || parsed < 0) return null;
    return MenuItemVariantOption(labelAr: ar, labelEn: en, price: parsed);
  }
}

List<ItemSizeRow> itemSizesFromModel(List<MenuItemSizeOption> sizes) {
  return sizes
      .map(
        (size) => ItemSizeRow(
          id: const Uuid().v4(),
          nameAr: size.nameAr,
          nameEn: size.nameEn,
          price: size.price.toString(),
        ),
      )
      .toList();
}

List<ItemVariantRow> itemVariantsFromModel(List<MenuItemVariantOption> variants) {
  return variants
      .map(
        (variant) => ItemVariantRow(
          id: const Uuid().v4(),
          labelAr: variant.labelAr,
          labelEn: variant.labelEn,
          price: variant.price.toString(),
        ),
      )
      .toList();
}

double resolveItemBasePrice({
  required ItemPriceMode mode,
  required String singlePriceText,
  required List<ItemSizeRow> sizes,
}) {
  if (mode == ItemPriceMode.single) {
    return double.tryParse(singlePriceText.trim()) ?? 0;
  }
  final prices = sizes
      .map((row) => double.tryParse(row.price.trim()))
      .whereType<double>()
      .where((p) => p >= 0)
      .toList();
  if (prices.isEmpty) return 0;
  return prices.reduce((a, b) => a < b ? a : b);
}

Map<String, dynamic> buildItemSavePayload({
  required String nameAr,
  required String nameEn,
  required String descriptionAr,
  required String descriptionEn,
  required int? categoryId,
  required ItemPriceMode priceMode,
  required String singlePriceText,
  required List<ItemSizeRow> sizes,
  required List<ItemVariantRow> variants,
  required String discountPercentText,
  required bool isAvailable,
  String? imageUrl,
}) {
  final normalizedSizes = priceMode == ItemPriceMode.multiple
      ? sizes
          .map((row) => row.toOption())
          .whereType<MenuItemSizeOption>()
          .map((row) => row.toJson())
          .toList()
      : <Map<String, dynamic>>[];

  final normalizedVariants = variants
      .map((row) => row.toOption())
      .whereType<MenuItemVariantOption>()
      .map((row) => row.toJson())
      .toList();

  final descAr = descriptionAr.trim();
  final descEn = descriptionEn.trim();
  final discountText = discountPercentText.trim();
  final url = imageUrl?.trim();

  return {
    'nameAr': nameAr.trim(),
    'nameEn': nameEn.trim(),
    if (descAr.isNotEmpty) 'descriptionAr': descAr,
    if (descEn.isNotEmpty) 'descriptionEn': descEn,
    'categoryId': categoryId,
    'price': resolveItemBasePrice(
      mode: priceMode,
      singlePriceText: singlePriceText,
      sizes: sizes,
    ),
    if (discountText.isNotEmpty)
      'discountPercent': int.tryParse(discountText),
    'sizes': normalizedSizes,
    'variants': normalizedVariants,
    'isAvailable': isAvailable,
    if (url != null && url.isNotEmpty) ...{
      'image': url,
      'imageUrl': url,
    },
  };
}

String? validateSizes({
  required ItemPriceMode mode,
  required List<ItemSizeRow> sizes,
  required String nameArRequired,
  required String nameEnRequired,
  required String priceRequired,
  required String sizesRequired,
}) {
  if (mode != ItemPriceMode.multiple) return null;
  if (sizes.isEmpty) return sizesRequired;
  for (final row in sizes) {
    if (row.nameAr.trim().isEmpty) return nameArRequired;
    if (row.nameEn.trim().isEmpty) return nameEnRequired;
    final price = double.tryParse(row.price.trim());
    if (price == null || price < 0) return priceRequired;
  }
  return null;
}

String? validateVariants({
  required List<ItemVariantRow> variants,
  required String nameArRequired,
  required String nameEnRequired,
  required String priceRequired,
}) {
  if (variants.isEmpty) return null;
  for (final row in variants) {
    if (row.labelAr.trim().isEmpty) return nameArRequired;
    if (row.labelEn.trim().isEmpty) return nameEnRequired;
    final price = double.tryParse(row.price.trim());
    if (price == null || price < 0) return priceRequired;
  }
  return null;
}

String? itemOptionsSummary({
  required List<MenuItemSizeOption> sizes,
  required List<MenuItemVariantOption> variants,
  required String sizesCountLabel,
  required String addOnsCountLabel,
}) {
  final parts = <String>[];
  if (sizes.isNotEmpty) {
    parts.add(
      sizesCountLabel.replaceAll('{count}', '${sizes.length}'),
    );
  }
  if (variants.isNotEmpty) {
    parts.add(
      addOnsCountLabel.replaceAll('{count}', '${variants.length}'),
    );
  }
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}
