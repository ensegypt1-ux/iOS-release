import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import 'import_bulk_save_result.dart';
import 'import_save_plan.dart';

enum ImportDuplicateResolution { keep, skip, edit }

class ImportDuplicateMeta {
  ImportDuplicateMeta({
    required this.status,
    this.existingItemId,
    this.existingPrice,
    this.resolution = ImportDuplicateResolution.skip,
  });

  final String status;
  final int? existingItemId;
  final double? existingPrice;
  ImportDuplicateResolution resolution;
}

class ImportReviewCategory {
  ImportReviewCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.imageUrl,
    this.items = const [],
    this.flags = const [],
    this.isRemoved = false,
    this.matchedCategoryId,
  });

  final String id;
  String nameAr;
  String nameEn;
  String? imageUrl;
  List<ImportReviewItem> items;
  List<String> flags;
  bool isRemoved;

  /// Existing menu category id when names match snapshot (no new category created).
  int? matchedCategoryId;
}

class ImportReviewVariant {
  ImportReviewVariant({
    required this.id,
    required this.label,
    this.labelAr,
    this.labelEn,
    this.price,
    this.duplicateMeta,
  });

  final String id;
  String label;
  String? labelAr;
  String? labelEn;
  double? price;
  ImportDuplicateMeta? duplicateMeta;
}

class ImportReviewItem {
  ImportReviewItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.price,
    this.descriptionAr,
    this.descriptionEn,
    this.imageUrl,
    this.isAvailable = true,
    this.isRemoved = false,
    this.variants = const [],
  });

  final String id;
  String nameAr;
  String nameEn;
  double? price;
  String? descriptionAr;
  String? descriptionEn;
  String? imageUrl;
  bool isAvailable;
  bool isRemoved;
  List<ImportReviewVariant> variants;
  ImportDuplicateMeta? duplicateMeta;
}

class MenuImportAnalyzeResult {
  const MenuImportAnalyzeResult({
    required this.categories,
    this.detectedCurrency,
  });

  final List<ImportReviewCategory> categories;
  final String? detectedCurrency;
}

class MenuImportRepository {
  MenuImportRepository(this._client);

  final OwnerApiClient _client;

  Future<MenuImportAnalyzeResult> analyzeMenuImage({
    required int menuId,
    required String filePath,
    required String locale,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
        'menuId': menuId.toString(),
        'locale': locale,
      });
      final response = await _client.postMultipart<Map<String, dynamic>>(
        '/owner/menus/$menuId/import',
        formData: formData,
        receiveTimeout: const Duration(seconds: 90),
        sendTimeout: const Duration(seconds: 60),
      );

      final body = response.data ?? {};
      final raw = body['raw'] ?? body['data'] ?? body;

      final categories = parseImportRaw(raw, locale: locale);
      final itemCount = categories.fold<int>(
        0,
        (sum, cat) => sum + cat.items.length,
      );

      if (categories.isEmpty || itemCount == 0) {
        throw ApiException(
          message: locale == 'ar'
              ? 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø£ØµÙ†Ø§Ù'
              : 'No menu items were found',
          errorType: 'empty_result',
        );
      }

      return MenuImportAnalyzeResult(
        categories: categories,
        detectedCurrency: _detectCurrency(raw),
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 503) {
        throw ApiException(
          message: locale == 'ar'
              ? 'Ø®Ø¯Ù…Ø© Ø§Ø³ØªÙŠØ±Ø§Ø¯ Ø§Ù„Ù…Ù†ÙŠÙˆ ØºÙŠØ± Ù…ÙØ¹Ù‘Ù„Ø©'
              : 'AI import service is not configured',
          statusCode: 503,
          errorType: 'IMPORT_NOT_CONFIGURED',
        );
      }
      _client.throwApi(
        e,
        fallback: locale == 'ar'
            ? 'ØªØ¹Ø°Ø± Ø§Ù„Ø§ØªØµØ§Ù„ Ø¨Ø§Ù„Ø®Ø§Ø¯Ù…'
            : 'Could not reach the server',
        locale: locale,
      );
    }
  }

  Future<ImportBulkSaveResult> saveImport({
    required int menuId,
    required List<ImportReviewCategory> categories,
    String locale = 'ar',
    int skippedDuplicates = 0,
  }) async {
    final plan = buildImportSavePlan(categories);
    var categoriesCreated = 0;
    var itemsCreated = 0;

    try {
      if (plan.bulkCategories.isNotEmpty) {
        final bulkResult = await bulkImport(
          menuId: menuId,
          categories: plan.bulkCategories,
          locale: locale,
        );
        categoriesCreated += bulkResult.categoriesCreated;
        itemsCreated += bulkResult.itemsCreated;
      }

      for (final itemBody in plan.existingCategoryItems) {
        await _client.post<dynamic>(
          '/owner/menus/$menuId/items',
          data: itemBody,
        );
        itemsCreated++;
      }

      return ImportBulkSaveResult(
        categoriesCreated: categoriesCreated,
        itemsCreated: itemsCreated,
        itemsSkipped: skippedDuplicates,
        message: 'Import save completed',
      );
    } on DioException catch (e) {
      _client.throwApi(
        e,
        fallback: locale == 'ar'
            ? 'فشل حفظ المنيو المستورد'
            : 'Failed to save imported menu',
        locale: locale,
      );
    }
  }

  Future<ImportBulkSaveResult> bulkImport({
    required int menuId,
    required List<Map<String, dynamic>> categories,
    String locale = 'ar',
    int skippedDuplicates = 0,
  }) async {
    try {
      // Frontend sends the categories array directly as JSON body.
      final response = await _client.post<dynamic>(
        '/owner/menus/$menuId/categories/bulk',
        data: categories,
      );
      return ImportBulkSaveResult.fromResponse(
        response.data,
        requestPayload: categories,
        skippedDuplicates: skippedDuplicates,
      );
    } on DioException catch (e) {
      _client.throwApi(
        e,
        fallback: locale == 'ar'
            ? 'ÙØ´Ù„ Ø­ÙØ¸ Ø§Ù„Ù…Ù†ÙŠÙˆ Ø§Ù„Ù…Ø³ØªÙˆØ±Ø¯'
            : 'Failed to save imported menu',
        locale: locale,
      );
    }
  }

  Future<Map<String, dynamic>> bulkImportCanUse(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories/bulk/canuse',
      );
      return response.data ?? {};
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to check import limit');
    }
  }
}

List<ImportReviewCategory> parseImportRaw(dynamic raw, {String locale = 'ar'}) {
  dynamic payload = raw;
  if (payload is String) {
    payload = jsonDecode(payload);
  }
  if (payload is Map && payload['raw'] != null) {
    payload = payload['raw'];
    if (payload is String) payload = jsonDecode(payload);
  }

  final categories = <ImportReviewCategory>[];
  var catIndex = 0;

  final nodes = _extractCategoryNodes(payload);

  for (final node in nodes) {
    if (node is! Map) continue;
    final map = Map<String, dynamic>.from(node);
    final nameAr =
        _pickString(map, ['nameAr', 'name_ar', 'nameArabic']) ??
        _pickString(map, ['name']) ??
        '';
    final nameEn =
        _pickString(map, ['nameEn', 'name_en', 'nameEnglish']) ?? nameAr;
    final flags = <String>[];
    if (map['flags'] is List) {
      flags.addAll((map['flags'] as List).map((e) => e.toString()));
    }
    final cat = ImportReviewCategory(
      id: 'cat-$catIndex',
      nameAr: nameAr,
      nameEn: nameEn,
      imageUrl: _pickString(map, ['imageUrl', 'image']),
      flags: flags,
      items: [],
    );
    catIndex++;

    final items =
        (map['items'] ?? map['products'] ?? map['menu_items'] ?? map['dishes'])
            as List? ??
        [];
    var itemIndex = 0;
    for (final itemNode in items) {
      if (itemNode is! Map) continue;
      final itemMap = Map<String, dynamic>.from(itemNode);
      final iNameAr =
          _pickString(itemMap, ['nameAr', 'name_ar', 'nameArabic']) ??
          _pickString(itemMap, ['name']) ??
          '';
      final iNameEn =
          _pickString(itemMap, ['nameEn', 'name_en', 'nameEnglish']) ?? iNameAr;
      var descAr = _pickString(itemMap, ['descriptionAr', 'description_ar']);
      var descEn = _pickString(itemMap, ['descriptionEn', 'description_en']);
      final descFallback = _pickString(itemMap, ['description']);
      if (descFallback != null && descAr == null && descEn == null) {
        if (_isMostlyArabic(descFallback)) {
          descAr = descFallback;
        } else {
          descEn = descFallback;
        }
      }

      final variants = _parseVariants(itemMap, '${cat.id}-item-$itemIndex');
      var price = _pickPrice(itemMap);
      if (variants.isNotEmpty) price = null;

      cat.items.add(
        ImportReviewItem(
          id: '${cat.id}-item-$itemIndex',
          nameAr: iNameAr,
          nameEn: iNameEn,
          price: price,
          descriptionAr: descAr,
          descriptionEn: descEn,
          imageUrl: _pickString(itemMap, ['imageUrl', 'image']),
          variants: variants,
        ),
      );
      itemIndex++;
    }

    if (cat.items.isNotEmpty ||
        cat.nameAr.isNotEmpty ||
        cat.nameEn.isNotEmpty) {
      categories.add(cat);
    }
  }

  return categories;
}

List<dynamic> _extractCategoryNodes(dynamic payload) {
  if (payload is! Map) return const [];

  final map = payload as Map<String, dynamic>;
  final candidates = [
    map['categories'],
    map['sections'],
    map['category'],
    (map['menu'] as Map?)?['categories'],
    (map['menu'] as Map?)?['sections'],
  ];

  for (final candidate in candidates) {
    if (candidate is List && candidate.isNotEmpty) {
      return candidate;
    }
  }

  final rootItems =
      (map['items'] ?? map['products'] ?? map['menu_items']) as List?;
  if (rootItems != null && rootItems.isNotEmpty) {
    return [
      {
        'nameAr': 'ØºÙŠØ± Ù…ØµÙ†Ù',
        'nameEn': 'Uncategorized',
        'items': rootItems,
      },
    ];
  }

  return const [];
}

String? _pickString(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value != null && value.toString().trim().isNotEmpty) {
      return value.toString().trim();
    }
  }
  return null;
}

double? _pickPrice(Map<String, dynamic> map) {
  final direct = map['price'];
  if (direct is num) return direct.toDouble();
  if (direct is String) return double.tryParse(direct);
  return null;
}

List<ImportReviewVariant> _parseVariants(
  Map<String, dynamic> itemMap,
  String itemId,
) {
  final nodes =
      (itemMap['variants'] ?? itemMap['sizes'] ?? itemMap['options'])
          as List? ??
      [];
  final variants = <ImportReviewVariant>[];
  var index = 0;
  for (final node in nodes) {
    if (node is! Map) continue;
    final map = Map<String, dynamic>.from(node);
    final labelAr = _pickString(map, [
      'labelAr',
      'label_ar',
      'nameAr',
      'name_ar',
    ]);
    final labelEn = _pickString(map, [
      'labelEn',
      'label_en',
      'nameEn',
      'name_en',
    ]);
    final fallback = _pickString(map, ['label', 'name', 'size']) ?? '';
    final label = labelAr ?? labelEn ?? fallback;
    variants.add(
      ImportReviewVariant(
        id: '$itemId-v-$index',
        label: label,
        labelAr: labelAr,
        labelEn: labelEn,
        price: _pickPrice(map) ?? _pickNumber(map, ['unitPrice', 'unit_price']),
      ),
    );
    index++;
  }
  return variants;
}

double? _pickNumber(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
  }
  return null;
}

bool _isMostlyArabic(String text) {
  final arabic = RegExp(r'[\u0600-\u06FF]').allMatches(text).length;
  final latin = RegExp(r'[a-zA-Z]').allMatches(text).length;
  if (arabic == 0 && latin == 0) return false;
  return arabic >= latin;
}

String? _detectCurrency(dynamic raw) {
  dynamic payload = raw;
  if (payload is String) {
    try {
      payload = jsonDecode(payload);
    } catch (_) {
      return null;
    }
  }
  if (payload is Map && payload['raw'] != null) {
    payload = payload['raw'];
    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } catch (_) {
        return null;
      }
    }
  }
  if (payload is! Map) return null;
  final currency = payload['currency']?.toString().trim().toUpperCase();
  if (currency != null && currency.isNotEmpty) return currency;
  return null;
}
