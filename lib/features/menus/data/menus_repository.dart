import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu.dart';
import 'menu_activity_local_store.dart';

class MenusRepository {
  MenusRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;
  MenuDetailResponse? _cachedMenuDetail;
  int? _cachedMenuDetailId;

  Future<List<MenuModel>> fetchMenus({required String locale}) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus',
        queryParameters: {'locale': locale},
      );
      final data = response.data;
      final list = data?['menus'] as List? ?? data as List?;
      return (list ?? [])
          .whereType<Map>()
          .map((e) => MenuModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load menus');
    }
  }

  Future<MenuDetailResponse> fetchMenuDetail(
    int menuId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _cachedMenuDetail;
      if (_cachedMenuDetailId == menuId && cached != null) {
        return cached;
      }
    } else {
      _invalidateMenuDetailCache(menuId);
    }

    try {
      final response =
          await _client.get<Map<String, dynamic>>('/owner/menus/$menuId');
      final detail = MenuDetailResponse.fromJson(response.data!);
      _cachedMenuDetail = detail;
      _cachedMenuDetailId = menuId;
      return detail;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load menu');
    }
  }

  void invalidateMenuDetailCache(int menuId) => _invalidateMenuDetailCache(menuId);

  void _invalidateMenuDetailCache(int menuId) {
    if (_cachedMenuDetailId == menuId) {
      _cachedMenuDetail = null;
      _cachedMenuDetailId = null;
    }
  }

  Future<SlugCheckResponse> checkSlug(String slug) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/check-slug',
        queryParameters: {'slug': slug},
      );
      return SlugCheckResponse.fromJson(response.data!);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to check slug');
    }
  }

  Future<Map<String, dynamic>> createMenu(Map<String, dynamic> body) async {
    try {
      final response =
          await _client.post<Map<String, dynamic>>('/owner/menus', data: body);
      final data = response.data ?? {};
      final menuId = (data['menu']?['id'] as num?)?.toInt() ??
          (data['menuId'] as num?)?.toInt();
      if (menuId != null && menuId > 0) {
        await _recorder.record(
          menuId: menuId,
          actionKind: MenuActivityActionKind.created,
          entityType: MenuActivityEntityType.menu,
          entityId: '$menuId',
          entityName: localizedNameFromBody(body) ?? body['slug']?.toString(),
        );
      }
      return data;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create menu');
    }
  }

  Future<void> updateMenu(int menuId, Map<String, dynamic> body) async {
    try {
      await _client.put<Map<String, dynamic>>('/owner/menus/$menuId', data: body);
      _invalidateMenuDetailCache(menuId);
      await _recordMenuFieldUpdates(menuId, body);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update menu');
    }
  }

  Future<void> _recordMenuFieldUpdates(
    int menuId,
    Map<String, dynamic> body,
  ) async {
    const themeKeys = {
      'theme',
      'logo',
      'footerLogo',
      'footerDescriptionEn',
      'footerDescriptionAr',
    };
    const contactKeys = {
      'phone',
      'address',
      'addressAr',
      'socialFacebook',
      'socialInstagram',
      'socialTwitter',
      'socialTiktok',
      'socialSnapchat',
      'socialWhatsapp',
    };
    const settingsKeys = {
      'currency',
      'isActive',
      'slug',
      'name',
      'nameAr',
      'nameEn',
    };

    if (body.keys.any(themeKeys.contains)) {
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.theme,
        entityId: '$menuId',
      );
    }
    if (body.keys.any(contactKeys.contains)) {
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.contact,
        entityId: '$menuId',
      );
    }
    if (body.containsKey('workingHours')) {
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.workingHours,
        entityId: '$menuId',
      );
    }
    if (body.keys.any(settingsKeys.contains)) {
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.settings,
        entityId: '$menuId',
      );
    }
  }

  Future<void> deleteMenu(int menuId, {String? entityName}) async {
    try {
      await _client.delete<Map<String, dynamic>>('/owner/menus/$menuId');
      _invalidateMenuDetailCache(menuId);
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.menu,
        entityId: '$menuId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete menu');
    }
  }

  Future<Map<String, dynamic>> fetchSubscription() async {
    try {
      final response =
          await _client.get<Map<String, dynamic>>('/owner/user/subscription');
      return response.data ?? {};
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load subscription');
    }
  }
}
