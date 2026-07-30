import 'package:dio/dio.dart';

import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_item.dart';
import '../../../core/network/owner_api_client.dart';
import '../../menus/data/menu_activity_local_store.dart';

class ItemsRepository {
  ItemsRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<({List<MenuItemModel> items, PaginationMeta pagination})> fetchItems({
    required int menuId,
    int page = 1,
    int limit = 12,
    String? search,
    int? categoryId,
    bool? available,
    String locale = 'ar',
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/items',
        queryParameters: {
          'page': page,
          'limit': limit,
          'locale': locale,
          if (search != null && search.isNotEmpty) 'search': search,
          'categoryId': ?categoryId,
          if (available != null) 'available': available.toString(),
        },
      );
      final data = response.data!;
      final items = (data['items'] as List? ?? [])
          .whereType<Map>()
          .map((e) => MenuItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final pagination = PaginationMeta.fromJson(
        Map<String, dynamic>.from(data['pagination'] as Map? ?? {}),
      );
      return (items: items, pagination: pagination);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load items');
    }
  }

  Future<MenuItemModel> fetchItem({
    required int menuId,
    required int itemId,
    String locale = 'ar',
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/items/$itemId',
        queryParameters: {'locale': locale},
      );
      return MenuItemModel.fromJson(
        Map<String, dynamic>.from(response.data!['item'] as Map),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load item');
    }
  }

  Future<int?> createItem(int menuId, Map<String, dynamic> body) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/items',
        data: body,
      );
      final numericId = (response.data?['itemId'] as num?)?.toInt() ??
          (response.data?['item']?['id'] as num?)?.toInt();
      final itemId = numericId?.toString();
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.created,
        entityType: MenuActivityEntityType.item,
        entityId: itemId,
        entityName: localizedNameFromBody(body),
      );
      return numericId;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create item');
    }
  }

  Future<void> updateItem(
    int menuId,
    int itemId,
    Map<String, dynamic> body,
  ) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/items/$itemId',
        data: body,
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.item,
        entityId: '$itemId',
        entityName: localizedNameFromBody(body),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update item');
    }
  }

  Future<void> deleteItem(
    int menuId,
    int itemId, {
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/items/$itemId',
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.item,
        entityId: '$itemId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete item');
    }
  }

  Future<List<MenuItemModel>> fetchAllItems({
    required int menuId,
    int? categoryId,
    String locale = 'ar',
    int pageLimit = 100,
  }) async {
    final limit = pageLimit.clamp(1, 100);
    final all = <MenuItemModel>[];
    final seen = <int>{};
    var page = 1;
    var totalPages = 1;
    do {
      final result = await fetchItems(
        menuId: menuId,
        page: page,
        limit: limit,
        categoryId: categoryId,
        locale: locale,
      );
      for (final item in result.items) {
        if (seen.add(item.id)) {
          all.add(item);
        }
      }
      totalPages = result.pagination.totalPages < 1
          ? 1
          : result.pagination.totalPages;
      page++;
    } while (page <= totalPages);
    all.sort((a, b) {
      final byOrder = a.sortOrder.compareTo(b.sortOrder);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
    return all;
  }
}
