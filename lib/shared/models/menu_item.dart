import 'dart:convert';

class MenuItemSizeOption {
  const MenuItemSizeOption({
    required this.nameAr,
    required this.nameEn,
    required this.price,
  });

  final String nameAr;
  final String nameEn;
  final double price;

  Map<String, dynamic> toJson() => {
        'nameAr': nameAr,
        'nameEn': nameEn,
        'price': price,
      };
}

class MenuItemVariantOption {
  const MenuItemVariantOption({
    required this.labelAr,
    required this.labelEn,
    required this.price,
  });

  final String labelAr;
  final String labelEn;
  final double price;

  Map<String, dynamic> toJson() => {
        'labelAr': labelAr,
        'labelEn': labelEn,
        'price': price,
      };
}

class MenuItemModel {
  const MenuItemModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    this.categoryId,
    this.descriptionAr,
    this.descriptionEn,
    this.originalPrice,
    this.discountPercent,
    this.sizes = const [],
    this.variants = const [],
    this.image,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final int? categoryId;
  final double price;
  final double? originalPrice;
  final int? discountPercent;
  final List<MenuItemSizeOption> sizes;
  final List<MenuItemVariantOption> variants;
  final String? image;
  final bool isAvailable;
  final int sortOrder;

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  bool get hasMultipleSizes => sizes.isNotEmpty;

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: (json['id'] as num).toInt(),
      nameAr: json['nameAr']?.toString() ??
          json['name_ar']?.toString() ??
          json['name']?.toString() ??
          '',
      nameEn: json['nameEn']?.toString() ??
          json['name_en']?.toString() ??
          json['name']?.toString() ??
          '',
      descriptionAr: json['descriptionAr']?.toString() ??
          json['description_ar']?.toString(),
      descriptionEn: json['descriptionEn']?.toString() ??
          json['description_en']?.toString(),
      categoryId: (json['categoryId'] as num?)?.toInt(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
      discountPercent: (json['discountPercent'] as num?)?.toInt(),
      sizes: parseMenuItemSizes(json['sizes']),
      variants: parseMenuItemVariants(json['variants']),
      image: json['image']?.toString() ?? json['imageUrl']?.toString(),
      isAvailable: json['isAvailable'] == true || json['available'] == true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

List<MenuItemSizeOption> parseMenuItemSizes(dynamic raw) {
  final list = _coerceJsonList(raw);
  if (list == null || list.isEmpty) return const [];

  final sizes = <MenuItemSizeOption>[];
  for (final entry in list) {
    if (entry is! Map) continue;
    final row = Map<String, dynamic>.from(entry);
    final nameAr = _pickString(row['nameAr']) ??
        _pickString(row['name_ar']) ??
        _pickString(row['labelAr']) ??
        _pickString(row['label']);
    final nameEn = _pickString(row['nameEn']) ??
        _pickString(row['name_en']) ??
        _pickString(row['labelEn']) ??
        _pickString(row['label']);
    final price = _pickPrice(row['price']);
    if (nameAr == null || nameEn == null || price == null) continue;
    sizes.add(
      MenuItemSizeOption(nameAr: nameAr, nameEn: nameEn, price: price),
    );
  }
  return sizes;
}

List<MenuItemVariantOption> parseMenuItemVariants(dynamic raw) {
  final list = _coerceJsonList(raw);
  if (list == null || list.isEmpty) return const [];

  final variants = <MenuItemVariantOption>[];
  for (final entry in list) {
    if (entry is! Map) continue;
    final row = Map<String, dynamic>.from(entry);
    final labelAr = _pickString(row['labelAr']) ??
        _pickString(row['label_ar']) ??
        _pickString(row['nameAr']) ??
        _pickString(row['label']);
    final labelEn = _pickString(row['labelEn']) ??
        _pickString(row['label_en']) ??
        _pickString(row['nameEn']) ??
        _pickString(row['label']);
    final price = _pickPrice(row['price']);
    if (labelAr == null || labelEn == null || price == null) continue;
    variants.add(
      MenuItemVariantOption(labelAr: labelAr, labelEn: labelEn, price: price),
    );
  }
  return variants;
}

List<dynamic>? _coerceJsonList(dynamic raw) {
  if (raw == null) return null;
  if (raw is List) return raw;
  if (raw is String && raw.isNotEmpty) {
    try {
      final parsed = jsonDecode(raw);
      return parsed is List ? parsed : null;
    } catch (_) {
      return null;
    }
  }
  return null;
}

String? _pickString(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

double? _pickPrice(dynamic value) {
  if (value == null || value == '') return null;
  final n = value is num ? value.toDouble() : double.tryParse('$value');
  if (n == null || !n.isFinite || n < 0) return null;
  return (n * 100).roundToDouble() / 100;
}
