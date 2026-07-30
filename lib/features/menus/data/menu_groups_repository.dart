import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';

class MenuGroupsRepository {
  MenuGroupsRepository(this._client);

  final OwnerApiClient _client;

  Future<List<Map<String, dynamic>>> listGroups() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menu-groups',
      );
      final list = response.data?['groups'] as List? ?? const [];
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load menu groups');
    }
  }

  Future<Map<String, dynamic>> createGroup({
    required String name,
    required List<int> menuIds,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menu-groups',
        data: {
          'name': name.trim(),
          'menuIds': menuIds,
        },
      );
      return response.data ?? const {};
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create menu group');
    }
  }

  Future<Map<String, dynamic>> updateGroup(
    int groupId, {
    String? name,
    List<int>? menuIds,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (name != null) body['name'] = name.trim();
      if (menuIds != null) body['menuIds'] = menuIds;
      final response = await _client.put<Map<String, dynamic>>(
        '/owner/menu-groups/$groupId',
        data: body,
      );
      return response.data ?? const {};
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update menu group');
    }
  }

  Future<Map<String, dynamic>> addMenuToGroup({
    required int groupId,
    required int menuId,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menu-groups/$groupId/menus',
        data: {'menuId': menuId},
      );
      return response.data ?? const {};
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to add menu to group');
    }
  }

  /// Dissolves the group (ungroups menus; does not delete menu records).
  Future<void> deleteGroup(int groupId) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menu-groups/$groupId',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete menu group');
    }
  }

  /// Updates membership, or dissolves the group when fewer than 2 menus remain.
  Future<void> updateMembership({
    required int groupId,
    required List<int> menuIds,
  }) async {
    if (menuIds.length >= 2) {
      await updateGroup(groupId, menuIds: menuIds);
      return;
    }
    await deleteGroup(groupId);
  }
}

final menuGroupsRepositoryProvider = Provider<MenuGroupsRepository>((ref) {
  return MenuGroupsRepository(ref.watch(apiClientProvider));
});
