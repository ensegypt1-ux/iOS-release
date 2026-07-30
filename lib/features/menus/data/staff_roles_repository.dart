import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';

/// Mirrors backend `dbo.MenuStaffRoles` row — an account-level RBAC role
/// (`ownerUserId`), shared by every menu of the account.
class StaffRole {
  const StaffRole({
    required this.id,
    required this.name,
    required this.permissions,
    this.nameEn,
    this.isDefault = false,
    this.staffCount = 0,
  });

  final int id;

  /// Primary (Arabic) name and the uniqueness key inside the account.
  final String name;

  /// Optional English name; consumers fall back to [name] when absent.
  final String? nameEn;
  final List<String> permissions;

  /// Seeded roles are read-only upstream — duplicate them to get a copy.
  final bool isDefault;
  final int staffCount;

  bool get isInUse => staffCount > 0;

  String displayName(String locale) {
    if (locale != 'ar') {
      final english = nameEn?.trim() ?? '';
      if (english.isNotEmpty) return english;
    }
    return name;
  }

  factory StaffRole.fromJson(Map<String, dynamic> json) {
    final permissionsRaw = json['permissions'];
    final nameEn = json['nameEn']?.toString().trim();
    return StaffRole(
      id: parseIntSafe(json['id']),
      name: json['name']?.toString().trim() ?? '',
      nameEn: nameEn == null || nameEn.isEmpty ? null : nameEn,
      permissions: permissionsRaw is List
          ? permissionsRaw.map((e) => e.toString()).toList()
          : const [],
      isDefault: parseBoolSafe(json['isDefault'], defaultValue: false),
      staffCount: parseIntSafe(json['staffCount']),
    );
  }
}

/// Mirrors backend `StaffPermissionMeta` (static catalog metadata).
class StaffPermissionMeta {
  const StaffPermissionMeta({
    required this.key,
    required this.group,
    required this.dependsOn,
  });

  final String key;
  final String group;
  final List<String> dependsOn;

  factory StaffPermissionMeta.fromJson(Map<String, dynamic> json) {
    final dependsOnRaw = json['dependsOn'];
    return StaffPermissionMeta(
      key: json['key']?.toString() ?? '',
      group: json['group']?.toString() ?? 'menu',
      dependsOn: dependsOnRaw is List
          ? dependsOnRaw.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class StaffPermissionsCatalog {
  const StaffPermissionsCatalog({
    required this.groups,
    required this.permissions,
  });

  final List<String> groups;
  final List<StaffPermissionMeta> permissions;

  static const empty = StaffPermissionsCatalog(groups: [], permissions: []);

  /// Expands [keys] with every transitive dependency (mirrors backend logic).
  List<String> expandWithDependencies(Iterable<String> keys) {
    final byKey = {for (final p in permissions) p.key: p};
    final resolved = <String>{};

    void visit(String key) {
      if (resolved.contains(key)) return;
      final meta = byKey[key];
      if (meta == null) return;
      resolved.add(key);
      for (final dep in meta.dependsOn) {
        visit(dep);
      }
    }

    for (final key in keys) {
      visit(key);
    }
    return permissions
        .where((p) => resolved.contains(p.key))
        .map((p) => p.key)
        .toList();
  }

  /// Keys required by at least one currently-selected permission (cannot be
  /// unchecked directly — mirrors web `lockedDependencyKeys`).
  Set<String> lockedDependencyKeys(Iterable<String> selected) {
    final byKey = {for (final p in permissions) p.key: p};
    final selectedSet = selected.toSet();
    final locked = <String>{};

    void markDeps(String key) {
      final meta = byKey[key];
      if (meta == null) return;
      for (final dep in meta.dependsOn) {
        locked.add(dep);
        markDeps(dep);
      }
    }

    for (final key in selectedSet) {
      markDeps(key);
    }
    return locked;
  }

  /// Permissions grouped by `group`, preserving [groups] catalog order.
  Map<String, List<StaffPermissionMeta>> permissionsByGroup() {
    final byGroup = <String, List<StaffPermissionMeta>>{
      for (final g in groups) g: <StaffPermissionMeta>[],
    };
    for (final perm in permissions) {
      byGroup.putIfAbsent(perm.group, () => []).add(perm);
    }
    return byGroup;
  }
}

class StaffRolesRepository {
  StaffRolesRepository(this._client);

  final OwnerApiClient _client;

  static const _accountRolesPath = '/owner/dashboard/staff-roles';

  /// Roles belong to the account, not to a menu. The per-menu endpoint still
  /// resolves to this same catalog and stays available for older builds.
  Future<List<StaffRole>> fetchRoles() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        _accountRolesPath,
      );
      final raw = response.data?['roles'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => StaffRole.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load staff roles');
    }
  }

  Future<StaffRole> createRole({
    required String name,
    required List<String> permissions,
    String? nameEn,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        _accountRolesPath,
        data: {
          'name': name.trim(),
          'nameEn': nameEn?.trim() ?? '',
          'permissions': permissions,
        },
      );
      final role = response.data?['role'];
      if (role is Map) {
        return StaffRole.fromJson(Map<String, dynamic>.from(role));
      }
      throw Exception('Invalid create role response');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create role');
    }
  }

  Future<StaffRole> updateRole(
    int roleId, {
    required String name,
    required List<String> permissions,
    String? nameEn,
  }) async {
    try {
      final response = await _client.put<Map<String, dynamic>>(
        '$_accountRolesPath/$roleId',
        data: {
          'name': name.trim(),
          'nameEn': nameEn?.trim() ?? '',
          'permissions': permissions,
        },
      );
      final role = response.data?['role'];
      if (role is Map) {
        return StaffRole.fromJson(Map<String, dynamic>.from(role));
      }
      throw Exception('Invalid update role response');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update role');
    }
  }

  Future<void> deleteRole(int roleId) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '$_accountRolesPath/$roleId',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete role');
    }
  }

  Future<StaffPermissionsCatalog> fetchPermissionsCatalog() async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/staff-permissions/catalog',
      );
      final data = response.data ?? const {};
      final groupsRaw = data['groups'];
      final permissionsRaw = data['permissions'];
      return StaffPermissionsCatalog(
        groups: groupsRaw is List
            ? groupsRaw.map((e) => e.toString()).toList()
            : const [],
        permissions: permissionsRaw is List
            ? permissionsRaw
                  .whereType<Map>()
                  .map(
                    (e) => StaffPermissionMeta.fromJson(
                      Map<String, dynamic>.from(e),
                    ),
                  )
                  .toList()
            : const [],
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load permissions catalog');
    }
  }
}

final staffRolesRepositoryProvider = Provider<StaffRolesRepository>((ref) {
  return StaffRolesRepository(ref.watch(apiClientProvider));
});
