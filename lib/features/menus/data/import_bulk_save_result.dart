/// Normalized result from `POST /owner/menus/:id/categories/bulk`.
class ImportBulkSaveResult {
  const ImportBulkSaveResult({
    required this.categoriesCreated,
    required this.itemsCreated,
    this.itemsSkipped = 0,
    this.warnings = const [],
    this.message,
    this.partial = false,
  });

  final int categoriesCreated;
  final int itemsCreated;
  final int itemsSkipped;
  final List<String> warnings;
  final String? message;
  final bool partial;

  bool get hasWarnings => warnings.isNotEmpty;

  factory ImportBulkSaveResult.fromResponse(
    dynamic data, {
    required List<Map<String, dynamic>> requestPayload,
    int skippedDuplicates = 0,
  }) {
    final map = _asStringKeyMap(data);
    final payloadCats = requestPayload.length;
    final payloadItems = _countPayloadItems(requestPayload);

    if (map == null) {
      return ImportBulkSaveResult(
        categoriesCreated: payloadCats,
        itemsCreated: payloadItems,
        itemsSkipped: skippedDuplicates,
        message: 'empty_response',
      );
    }

    final summary = _asStringKeyMap(map['summary']);
    final categories = map['categories'];
    final categoriesFromArray = categories is List ? categories.length : 0;

    final categoriesCreated =
        _readInt(map, ['categoriesCreated']) ??
        _readInt(summary, ['categoriesCreated', 'categoriesAdded']) ??
        (categoriesFromArray > 0 ? categoriesFromArray : payloadCats);

    final itemsCreated =
        _readInt(map, ['itemsCreated']) ??
        _readInt(summary, ['itemsCreated', 'itemsAdded']) ??
        _countItemsInCategoriesArray(categories) ??
        payloadItems;

    final itemsSkipped =
        _readInt(map, ['itemsSkipped', 'skippedItems']) ??
        _readInt(summary, ['itemsSkipped', 'itemsSkippedDuplicate']) ??
        skippedDuplicates;

    final warnings = _readWarnings(map, summary);
    final partial =
        warnings.isNotEmpty ||
        (payloadItems > 0 && itemsCreated < payloadItems - itemsSkipped);

    return ImportBulkSaveResult(
      categoriesCreated: categoriesCreated,
      itemsCreated: itemsCreated,
      itemsSkipped: itemsSkipped,
      warnings: warnings,
      message: map['message']?.toString(),
      partial: partial,
    );
  }
}

Map<String, dynamic>? _asStringKeyMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

int? _readInt(Map<String, dynamic>? map, List<String> keys) {
  if (map == null) return null;
  for (final key in keys) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return null;
}

int _countPayloadItems(List<Map<String, dynamic>> categories) {
  return categories.fold<int>(
    0,
    (sum, cat) => sum + ((cat['items'] as List?)?.length ?? 0),
  );
}

int? _countItemsInCategoriesArray(dynamic categories) {
  if (categories is! List) return null;
  var total = 0;
  for (final cat in categories) {
    final map = _asStringKeyMap(cat);
    if (map == null) continue;
    total += (map['items'] as List?)?.length ?? 0;
  }
  return total > 0 ? total : null;
}

List<String> _readWarnings(
  Map<String, dynamic> map,
  Map<String, dynamic>? summary,
) {
  final warnings = <String>[];
  for (final source in [map, ?summary]) {
    final raw = source['warnings'] ?? source['validationWarnings'];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is String && entry.trim().isNotEmpty) {
          warnings.add(entry.trim());
        } else if (entry is Map) {
          final text = entry['message'] ?? entry['error'] ?? entry['warning'];
          if (text != null && text.toString().trim().isNotEmpty) {
            warnings.add(text.toString().trim());
          }
        }
      }
    }
  }
  return warnings;
}
