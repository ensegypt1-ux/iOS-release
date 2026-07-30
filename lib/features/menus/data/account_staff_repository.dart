import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import 'menu_activity_local_store.dart';
import 'menu_activity_recorder_provider.dart';
import 'staff_repository.dart';

/// Account-level staff management backed by `dashboard/staff`.
///
/// Staff belong to the account and reach menus through grants (`menuIds`), so
/// every write here replaces the whole grant set. The per-menu endpoints in
/// [StaffRepository] never create grants and are read-only from now on.
class AccountStaffRepository {
  AccountStaffRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  static const _basePath = '/owner/dashboard/staff';

  Future<List<MenuStaffMember>> fetchStaff() async {
    try {
      final response = await _client.get<dynamic>(_basePath);
      final data = response.data;
      List<dynamic> raw = [];
      if (data is List) {
        raw = data;
      } else if (data is Map) {
        raw = (data['staff'] as List?) ?? [];
      }
      return raw
          .whereType<Map>()
          .map((e) => MenuStaffMember.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.id > 0 && s.name.isNotEmpty)
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load staff');
    }
  }

  Future<MenuStaffMember> createStaff({
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        _basePath,
        data: body,
      );
      final staff = response.data?['staff'];
      if (staff is Map) {
        final member = MenuStaffMember.fromJson(
          Map<String, dynamic>.from(staff),
        );
        await _record(
          menuIds: member.menuIds,
          actionKind: MenuActivityActionKind.created,
          staffId: member.id,
          name: member.name,
        );
        return member;
      }
      throw Exception('Invalid create staff response');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create staff member');
    }
  }

  /// [previousMenuIds] keeps the local activity log accurate when a grant is
  /// revoked: the removal is worth logging on the menu that lost the member.
  Future<void> updateStaff(
    int staffId, {
    required Map<String, dynamic> body,
    List<int> previousMenuIds = const [],
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '$_basePath/$staffId',
        data: body,
      );
      final nextMenuIds = (body['menuIds'] as List?)
          ?.map((e) => int.tryParse('$e') ?? 0)
          .where((id) => id > 0);
      await _record(
        menuIds: {...previousMenuIds, ...?nextMenuIds},
        actionKind: MenuActivityActionKind.updated,
        staffId: staffId,
        name: body['name']?.toString(),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update staff member');
    }
  }

  Future<void> deleteStaff(
    int staffId, {
    List<int> menuIds = const [],
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>('$_basePath/$staffId');
      await _record(
        menuIds: menuIds,
        actionKind: MenuActivityActionKind.deleted,
        staffId: staffId,
        name: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete staff member');
    }
  }

  Future<void> _record({
    required Iterable<int> menuIds,
    required MenuActivityActionKind actionKind,
    required int staffId,
    String? name,
  }) async {
    for (final menuId in menuIds.toSet()) {
      await _recorder.record(
        menuId: menuId,
        actionKind: actionKind,
        entityType: MenuActivityEntityType.staff,
        entityId: '$staffId',
        entityName: name,
      );
    }
  }
}

final accountStaffRepositoryProvider = Provider<AccountStaffRepository>((ref) {
  return AccountStaffRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});
