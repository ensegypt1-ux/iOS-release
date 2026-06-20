import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';
import 'menu_activity_local_store.dart';
import 'menu_activity_recorder_provider.dart';

class MenuStaffMember {
  const MenuStaffMember({
    required this.id,
    required this.menuId,
    required this.name,
    required this.role,
    required this.isActive,
    this.email,
    this.phone,
    this.createdAt,
  });

  final int id;
  final int menuId;
  final String name;
  final String role;
  final bool isActive;
  final String? email;
  final String? phone;
  final String? createdAt;

  bool get isCashier {
    final r = role.toLowerCase().trim();
    return r == 'cashier' || r == 'casher';
  }

  bool get isWaiter => !isCashier;

  factory MenuStaffMember.fromJson(Map<String, dynamic> json) {
    return MenuStaffMember(
      id: parseIntSafe(json['id']),
      menuId: parseIntSafe(json['menuId']),
      name: json['name']?.toString().trim() ?? '',
      role: normalizeStaffRole(json['role']?.toString()),
      isActive: parseBoolSafe(json['isActive'], defaultValue: true),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

String normalizeStaffRole(String? raw) {
  final s = (raw ?? '').trim().toLowerCase();
  if (s == 'casher' || s == 'cashier') return 'cashier';
  return 'waiter';
}

class StaffRepository {
  StaffRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<List<MenuStaffMember>> fetchStaff(int menuId) async {
    try {
      final response = await _client.get<dynamic>(
        '/owner/menus/$menuId/staff',
      );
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

  Future<MenuStaffMember> createStaff(
    int menuId, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/staff',
        data: body,
      );
      final staff = response.data?['staff'];
      if (staff is Map) {
        final member = MenuStaffMember.fromJson(Map<String, dynamic>.from(staff));
        await _recorder.record(
          menuId: menuId,
          actionKind: MenuActivityActionKind.created,
          entityType: MenuActivityEntityType.staff,
          entityId: '${member.id}',
          entityName: member.name,
        );
        return member;
      }
      throw Exception('Invalid create staff response');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create staff member');
    }
  }

  Future<void> updateStaff(
    int menuId,
    int staffId, {
    required Map<String, dynamic> body,
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/staff/$staffId',
        data: body,
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.staff,
        entityId: '$staffId',
        entityName: body['name']?.toString(),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update staff member');
    }
  }

  Future<void> deleteStaff(
    int menuId,
    int staffId, {
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/staff/$staffId',
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.staff,
        entityId: '$staffId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete staff member');
    }
  }
}

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return StaffRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

/// Mirrors web `buildStaffPayload`.
Map<String, dynamic> buildStaffPayload({
  required String name,
  required bool isActive,
  required String role,
  String? email,
  String? password,
}) {
  final payload = <String, dynamic>{
    'name': name.trim(),
    'isActive': isActive,
    'role': normalizeStaffRole(role),
  };
  final mail = email?.trim() ?? '';
  if (mail.isNotEmpty) payload['email'] = mail;
  final pwd = password?.trim() ?? '';
  if (pwd.isNotEmpty) payload['password'] = pwd;
  return payload;
}
