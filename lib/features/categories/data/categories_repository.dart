import 'package:dio/dio.dart';

import '../../../shared/models/category.dart';
import '../../../shared/models/menu.dart';
import '../../../core/network/owner_api_client.dart';
import '../../menus/data/menu_activity_local_store.dart';

class CategoriesRepository {
  CategoriesRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<({List<CategoryModel> categories, PaginationMeta pagination})>
      fetchCategories({
    required int menuId,
    int page = 1,
    int limit = 12,
    String? search,
    String locale = 'ar',
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories',
        queryParameters: {
          'page': page,
          'limit': limit,
          'locale': locale,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      final data = response.data!;
      final categories = (data['categories'] as List? ?? [])
          .whereType<Map>()
          .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final pagination = PaginationMeta.fromJson(
        Map<String, dynamic>.from(data['pagination'] as Map? ?? {}),
      );
      return (categories: categories, pagination: pagination);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load categories');
    }
  }

  Future<List<CategoryModel>> fetchAllCategories({
    required int menuId,
    String locale = 'ar',
    int pageLimit = 100,
  }) async {
    final all = <CategoryModel>[];
    var page = 1;
    var totalPages = 1;
    do {
      final result = await fetchCategories(
        menuId: menuId,
        page: page,
        limit: pageLimit,
        locale: locale,
      );
      all.addAll(result.categories);
      totalPages = result.pagination.totalPages;
      page++;
    } while (page <= totalPages);
    return all;
  }

  Future<CategoryModel> fetchCategory({
    required int menuId,
    required int categoryId,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories/$categoryId',
      );
      return CategoryModel.fromJson(
        Map<String, dynamic>.from(response.data!['category'] as Map),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load category');
    }
  }

  Future<int?> createCategory(int menuId, Map<String, dynamic> body) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories',
        data: body,
      );
      final numericId = (response.data?['categoryId'] as num?)?.toInt() ??
          (response.data?['category']?['id'] as num?)?.toInt();
      final categoryId = numericId?.toString();
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.created,
        entityType: MenuActivityEntityType.category,
        entityId: categoryId,
        entityName: localizedNameFromBody(body),
      );
      return numericId;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create category');
    }
  }

  Future<void> updateCategory(
    int menuId,
    int categoryId,
    Map<String, dynamic> body, {
    String? entityName,
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories/$categoryId',
        data: body,
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.category,
        entityId: '$categoryId',
        entityName: localizedNameFromBody(body) ?? entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update category');
    }
  }

  Future<void> deleteCategory(
    int menuId,
    int categoryId, {
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/categories/$categoryId',
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.category,
        entityId: '$categoryId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete category');
    }
  }
}
