import 'package:dio/dio.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_activity.dart';
import 'staff_repository.dart';
import 'tables_repository.dart';

const _listLimit = 500;

class MenuActivityLabels {
  const MenuActivityLabels({
    required this.categoryCreated,
    required this.categoryUpdated,
    required this.itemCreated,
    required this.itemUpdated,
    required this.staffCreated,
    required this.tableCreated,
    required this.adCreated,
    required this.adUpdated,
    required this.settingsUpdated,
  });

  final String Function(String name) categoryCreated;
  final String Function(String name) categoryUpdated;
  final String Function(String name) itemCreated;
  final String Function(String name) itemUpdated;
  final String Function(String name) staffCreated;
  final String Function(String number) tableCreated;
  final String Function(String title) adCreated;
  final String Function(String title) adUpdated;
  final String settingsUpdated;
}

MenuActivityLabels menuActivityLabelsFromStrings(AppStrings s) {
  return MenuActivityLabels(
    categoryCreated: (name) =>
        s.t('activityActionCategoryCreated').replaceAll('{name}', name),
    categoryUpdated: (name) =>
        s.t('activityActionCategoryUpdated').replaceAll('{name}', name),
    itemCreated: (name) =>
        s.t('activityActionItemCreated').replaceAll('{name}', name),
    itemUpdated: (name) =>
        s.t('activityActionItemUpdated').replaceAll('{name}', name),
    staffCreated: (name) =>
        s.t('activityActionStaffCreated').replaceAll('{name}', name),
    tableCreated: (number) =>
        s.t('activityActionTableCreated').replaceAll('{number}', number),
    adCreated: (title) =>
        s.t('activityActionAdCreated').replaceAll('{title}', title),
    adUpdated: (title) =>
        s.t('activityActionAdUpdated').replaceAll('{title}', title),
    settingsUpdated: s.t('activityActionSettingsUpdated'),
  );
}

class MenuActivityAggregator {
  MenuActivityAggregator(
    this._client,
    this._staffRepo,
    this._tablesRepo,
  );

  final OwnerApiClient _client;
  final StaffRepository _staffRepo;
  final TablesRepository _tablesRepo;

  Future<MenuActivityPage> fetchAggregated({
    required int menuId,
    required String locale,
    required MenuActivityLabels labels,
    int page = 1,
    int limit = 20,
    String? query,
    bool includeProSources = true,
  }) async {
    final sources = await _fetchSourceData(
      menuId: menuId,
      locale: locale,
      includeProSources: includeProSources,
    );
    final built = _buildEntries(sources, locale, labels);
    final sorted = _sortEntries(built);
    final filtered = _filterEntries(sorted, query);
    return _paginate(filtered, page, limit);
  }

  Future<_ActivitySourceData> _fetchSourceData({
    required int menuId,
    required String locale,
    required bool includeProSources,
  }) async {
    final categoriesFuture = _fetchCategories(menuId, locale);
    final itemsFuture = _fetchItems(menuId, locale);
    final menuFuture = _fetchMenu(menuId);

    var staff = <MenuStaffMember>[];
    var tables = <MenuTable>[];
    var ads = <_AdSource>[];

    if (includeProSources) {
      final proResults = await Future.wait([
        _fetchStaffSafe(menuId),
        _fetchTablesSafe(menuId),
        _fetchAdsSafe(menuId),
      ]);
      staff = proResults[0] as List<MenuStaffMember>;
      tables = proResults[1] as List<MenuTable>;
      ads = proResults[2] as List<_AdSource>;
    }

    final results = await Future.wait([categoriesFuture, itemsFuture, menuFuture]);

    return _ActivitySourceData(
      categories: results[0] as List<_CategorySource>,
      items: results[1] as List<_ItemSource>,
      menu: results[2] as MenuModel?,
      staff: staff,
      tables: tables,
      ads: ads,
    );
  }

  Future<List<_CategorySource>> _fetchCategories(int menuId, String locale) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories',
        queryParameters: {'page': 1, 'limit': _listLimit, 'locale': locale},
      );
      final list = response.data?['categories'] as List? ?? [];
      return list
          .whereType<Map>()
          .map((e) => _CategorySource.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException {
      return [];
    }
  }

  Future<List<_ItemSource>> _fetchItems(int menuId, String locale) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/items',
        queryParameters: {'page': 1, 'limit': _listLimit, 'locale': locale},
      );
      final list = response.data?['items'] as List? ?? [];
      return list
          .whereType<Map>()
          .map((e) => _ItemSource.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException {
      return [];
    }
  }

  Future<MenuModel?> _fetchMenu(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId',
      );
      final menu = response.data?['menu'];
      if (menu is! Map) return null;
      return MenuModel.fromJson(Map<String, dynamic>.from(menu));
    } on DioException {
      return null;
    }
  }

  Future<List<MenuStaffMember>> _fetchStaffSafe(int menuId) async {
    try {
      return await _staffRepo.fetchStaff(menuId);
    } catch (_) {
      return [];
    }
  }

  Future<List<MenuTable>> _fetchTablesSafe(int menuId) async {
    try {
      return await _tablesRepo.fetchTables(menuId);
    } catch (_) {
      return [];
    }
  }

  Future<List<_AdSource>> _fetchAdsSafe(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/ads',
        queryParameters: {'page': 1, 'limit': _listLimit},
      );
      final data = response.data?['data'] as Map? ?? response.data;
      final list = (data?['ads'] as List?) ?? [];
      return list
          .whereType<Map>()
          .map((e) => _AdSource.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<MenuActivityEntry> _buildEntries(
    _ActivitySourceData data,
    String locale,
    MenuActivityLabels labels,
  ) {
    final entries = <MenuActivityEntry>[];

    for (final cat in data.categories) {
      final name = _localizedName(locale, cat.nameAr, cat.nameEn);
      entries.add(
        _makeEntry(
          id: 'category-created-${cat.id}',
          actionType: 'CATEGORY_CREATED',
          title: labels.categoryCreated(name),
          entityType: 'category',
          entityName: name,
          date: cat.createdAt ?? cat.updatedAt,
        ),
      );
      if (_isMeaningfulUpdate(cat.createdAt, cat.updatedAt)) {
        entries.add(
          _makeEntry(
            id: 'category-updated-${cat.id}',
            actionType: 'CATEGORY_UPDATED',
            title: labels.categoryUpdated(name),
            entityType: 'category',
            entityName: name,
            date: cat.updatedAt,
          ),
        );
      }
    }

    for (final item in data.items) {
      final name = _localizedName(
        locale,
        item.nameAr,
        item.nameEn,
        fallback: item.name,
      );
      entries.add(
        _makeEntry(
          id: 'item-created-${item.id}',
          actionType: 'ITEM_CREATED',
          title: labels.itemCreated(name),
          entityType: 'item',
          entityName: name,
          date: item.createdAt ?? item.updatedAt,
        ),
      );
      if (_isMeaningfulUpdate(item.createdAt, item.updatedAt)) {
        entries.add(
          _makeEntry(
            id: 'item-updated-${item.id}',
            actionType: 'ITEM_UPDATED',
            title: labels.itemUpdated(name),
            entityType: 'item',
            entityName: name,
            date: item.updatedAt,
          ),
        );
      }
    }

    for (final member in data.staff) {
      final name = member.name.trim().isEmpty ? '—' : member.name.trim();
      entries.add(
        _makeEntry(
          id: 'staff-created-${member.id}',
          actionType: 'STAFF_CREATED',
          title: labels.staffCreated(name),
          entityType: 'staff',
          entityName: name,
          date: member.createdAt,
        ),
      );
    }

    for (final table in data.tables) {
      final number =
          (table.tableNumber.trim().isEmpty ? '${table.id}' : table.tableNumber)
              .trim();
      entries.add(
        _makeEntry(
          id: 'table-created-${table.id}',
          actionType: 'TABLE_CREATED',
          title: labels.tableCreated(number),
          entityType: 'table',
          entityName: number,
          date: table.createdAt,
        ),
      );
    }

    for (final ad in data.ads) {
      final title = _adTitle(ad, locale);
      final adId = ad.id > 0 ? '${ad.id}' : title;
      entries.add(
        _makeEntry(
          id: 'ad-created-$adId',
          actionType: 'AD_CREATED',
          title: labels.adCreated(title),
          entityType: 'ad',
          entityName: title,
          date: ad.createdAt ?? ad.updatedAt,
        ),
      );
      if (_isMeaningfulUpdate(ad.createdAt, ad.updatedAt)) {
        entries.add(
          _makeEntry(
            id: 'ad-updated-$adId',
            actionType: 'AD_UPDATED',
            title: labels.adUpdated(title),
            entityType: 'ad',
            entityName: title,
            date: ad.updatedAt,
          ),
        );
      }
    }

    final menu = data.menu;
    if (menu != null && _isMeaningfulUpdate(menu.createdAt, menu.updatedAt)) {
      entries.add(
        _makeEntry(
          id: 'settings-updated-${menu.id}',
          actionType: 'SETTINGS_UPDATED',
          title: labels.settingsUpdated,
          entityType: 'settings',
          date: menu.updatedAt,
        ),
      );
    }

    return entries;
  }

  MenuActivityEntry _makeEntry({
    required String id,
    required String actionType,
    required String title,
    required String entityType,
    String? entityName,
    String? date,
  }) {
    final hasDate = date != null && date.trim().isNotEmpty;
    return MenuActivityEntry(
      id: id,
      actionType: actionType,
      title: title,
      entityType: entityType,
      entityName: entityName,
      createdAt: hasDate ? date : '',
      isUndated: !hasDate,
    );
  }

  List<MenuActivityEntry> _sortEntries(List<MenuActivityEntry> entries) {
    final sorted = [...entries];
    sorted.sort((a, b) {
      if (a.isUndated && !b.isUndated) return 1;
      if (!a.isUndated && b.isUndated) return -1;
      if (a.isUndated && b.isUndated) {
        return a.title.compareTo(b.title);
      }
      final aMs = _parseDate(a.createdAt) ?? 0;
      final bMs = _parseDate(b.createdAt) ?? 0;
      return bMs.compareTo(aMs);
    });
    return sorted;
  }

  List<MenuActivityEntry> _filterEntries(
    List<MenuActivityEntry> entries,
    String? query,
  ) {
    final q = query?.trim().toLowerCase();
    if (q == null || q.isEmpty) return entries;
    return entries.where((entry) {
      final haystack = [
        entry.title,
        entry.entityName,
        entry.actionType,
        entry.entityType,
      ].whereType<String>().join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  MenuActivityPage _paginate(
    List<MenuActivityEntry> entries,
    int page,
    int limit,
  ) {
    final total = entries.length;
    final safeLimit = limit < 1 ? 1 : limit;
    final totalPages = total == 0 ? 1 : (total / safeLimit).ceil();
    final safePage = page.clamp(1, totalPages);
    final start = (safePage - 1) * safeLimit;
    final end = (start + safeLimit).clamp(0, total);
    return MenuActivityPage(
      entries: entries.sublist(start, end),
      totalPages: totalPages,
      page: safePage,
      total: total,
    );
  }

  static String _localizedName(
    String locale,
    String? nameAr,
    String? nameEn, {
    String? fallback,
  }) {
    final ar = nameAr?.trim();
    final en = nameEn?.trim();
    final fb = fallback?.trim();
    if (locale == 'ar') return ar ?? en ?? fb ?? '—';
    return en ?? ar ?? fb ?? '—';
  }

  static String _adTitle(_AdSource ad, String locale) {
    return _localizedName(
      locale,
      ad.titleAr,
      ad.titleEn,
      fallback: ad.contentAr ?? ad.content,
    );
  }

  static int? _parseDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.millisecondsSinceEpoch;
  }

  static bool _isMeaningfulUpdate(String? createdAt, String? updatedAt) {
    final created = _parseDate(createdAt);
    final updated = _parseDate(updatedAt);
    if (created == null || updated == null) return false;
    return updated - created > 60000;
  }
}

class _ActivitySourceData {
  const _ActivitySourceData({
    required this.categories,
    required this.items,
    required this.staff,
    required this.tables,
    required this.ads,
    this.menu,
  });

  final List<_CategorySource> categories;
  final List<_ItemSource> items;
  final List<MenuStaffMember> staff;
  final List<MenuTable> tables;
  final List<_AdSource> ads;
  final MenuModel? menu;
}

class _CategorySource {
  const _CategorySource({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String? createdAt;
  final String? updatedAt;

  factory _CategorySource.fromJson(Map<String, dynamic> json) {
    return _CategorySource(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class _ItemSource {
  const _ItemSource({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.name,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String? name;
  final String? createdAt;
  final String? updatedAt;

  factory _ItemSource.fromJson(Map<String, dynamic> json) {
    return _ItemSource(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nameAr: json['nameAr']?.toString() ??
          json['name_ar']?.toString() ??
          json['name']?.toString() ??
          '',
      nameEn: json['nameEn']?.toString() ??
          json['name_en']?.toString() ??
          json['name']?.toString() ??
          '',
      name: json['name']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}

class _AdSource {
  const _AdSource({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    this.contentAr,
    this.content,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String titleAr;
  final String titleEn;
  final String? contentAr;
  final String? content;
  final String? createdAt;
  final String? updatedAt;

  factory _AdSource.fromJson(Map<String, dynamic> json) {
    return _AdSource(
      id: (json['id'] as num?)?.toInt() ?? 0,
      titleAr: json['titleAr']?.toString() ?? '',
      titleEn: json['title']?.toString() ?? '',
      contentAr: json['contentAr']?.toString(),
      content: json['content']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
