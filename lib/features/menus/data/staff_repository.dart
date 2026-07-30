import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';

class MenuStaffMember {
  const MenuStaffMember({
    required this.id,
    required this.menuId,
    required this.name,
    required this.isActive,
    this.menuIds = const [],
    this.roleId,
    this.roleName,
    this.legacyRole,
    this.email,
    this.phone,
    this.createdAt,
  });

  final int id;

  /// Deprecated legacy anchor, kept for display only — the backend re-points
  /// it to `menuIds.first`. Access is decided by [menuIds] (MenuStaffGrants).
  final int menuId;

  /// Menus this member may work on (grants). Authoritative.
  final List<int> menuIds;
  final String name;
  final bool isActive;
  final int? roleId;
  final String? roleName;

  /// Legacy `waiter`/`cashier` text kept for backward-compatible display only.
  final String? legacyRole;
  final String? email;
  final String? phone;
  final String? createdAt;

  bool get isCashier {
    final r = (legacyRole ?? '').toLowerCase().trim();
    return r == 'cashier' || r == 'casher';
  }

  String displayRoleName(String fallback) {
    final resolved = roleName?.trim() ?? '';
    return resolved.isNotEmpty ? resolved : fallback;
  }

  factory MenuStaffMember.fromJson(Map<String, dynamic> json) {
    final roleIdRaw = json['roleId'];
    final menuIdsRaw = json['menuIds'];
    return MenuStaffMember(
      id: parseIntSafe(json['id']),
      menuId: parseIntSafe(json['menuId']),
      menuIds: menuIdsRaw is List
          ? menuIdsRaw
                .map(parseIntSafe)
                .where((id) => id > 0)
                .toList(growable: false)
          : const [],
      name: json['name']?.toString().trim() ?? '',
      isActive: parseBoolSafe(json['isActive'], defaultValue: true),
      roleId: roleIdRaw == null ? null : parseIntSafe(roleIdRaw),
      roleName: json['roleName']?.toString(),
      legacyRole: json['role']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

/// Read-only per-menu roster. Writes moved to [AccountStaffRepository]:
/// `POST/PUT/DELETE /owner/menus/:menuId/staff` never touch `MenuStaffGrants`,
/// so a member created there is invisible to every grant-aware endpoint.
class StaffRepository {
  StaffRepository(this._client);

  final OwnerApiClient _client;

  /// Grant-aware upstream read (`GET` inner-joins `MenuStaffGrants`).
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

}

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return StaffRepository(ref.watch(apiClientProvider));
});

/// Mirrors the account staff payload: roleId-based RBAC plus the full grant
/// set. `menuIds` is always sent because upstream replaces grants wholesale —
/// a partial list silently revokes the menus it omits.
Map<String, dynamic> buildStaffPayload({
  required String name,
  required bool isActive,
  required int? roleId,
  required Iterable<int> menuIds,
  String? email,
  String? password,
}) {
  final grants = menuIds.where((id) => id > 0).toSet().toList()..sort();
  final payload = <String, dynamic>{
    'name': name.trim(),
    'isActive': isActive,
    'menuIds': grants,
    'roleId': ?roleId,
  };
  final mail = email?.trim() ?? '';
  if (mail.isNotEmpty) payload['email'] = mail;
  final pwd = password?.trim() ?? '';
  if (pwd.isNotEmpty) payload['password'] = pwd;
  return payload;
}
