import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';
import 'menu_activity_local_store.dart';
import 'menu_activity_recorder_provider.dart';

class MenuTable {
  const MenuTable({
    required this.id,
    required this.menuId,
    required this.tableNumber,
    required this.isActive,
    this.seats,
    this.createdAt,
  });

  final int id;
  final int menuId;
  final String tableNumber;
  final bool isActive;
  final int? seats;
  final String? createdAt;

  factory MenuTable.fromJson(Map<String, dynamic> json) {
    return MenuTable(
      id: parseIntSafe(json['id']),
      menuId: parseIntSafe(json['menuId']),
      tableNumber: json['tableNumber']?.toString().trim() ?? '',
      isActive: parseBoolSafe(json['isActive'], defaultValue: true),
      seats: parseIntSafe(json['seats'], -1) >= 0
          ? parseIntSafe(json['seats'])
          : null,
      createdAt: json['createdAt']?.toString(),
    );
  }
}

class TablesRepository {
  TablesRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<List<MenuTable>> fetchTables(int menuId) async {
    try {
      final response = await _client.get<dynamic>(
        '/owner/menus/$menuId/tables',
      );
      final data = response.data;
      List<dynamic> raw = [];
      if (data is List) {
        raw = data;
      } else if (data is Map) {
        raw = (data['tables'] as List?) ?? (data['data'] as List?) ?? [];
      }
      return raw
          .whereType<Map>()
          .map((e) => MenuTable.fromJson(Map<String, dynamic>.from(e)))
          .where((t) => t.id > 0 && t.tableNumber.isNotEmpty)
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load tables');
    }
  }

  Future<MenuTable> createTable(
    int menuId, {
    required String tableNumber,
    required bool isActive,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/tables',
        data: {'tableNumber': tableNumber, 'isActive': isActive},
      );
      final table = response.data?['table'];
      MenuTable created;
      if (table is Map<String, dynamic>) {
        created = MenuTable.fromJson(table);
      } else if (table is Map) {
        created = MenuTable.fromJson(Map<String, dynamic>.from(table));
      } else {
        throw Exception('Invalid create table response');
      }
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.created,
        entityType: MenuActivityEntityType.table,
        entityId: '${created.id}',
        entityName: created.tableNumber,
      );
      return created;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create table');
    }
  }

  Future<void> updateTable(
    int menuId,
    int tableId, {
    required String tableNumber,
    required bool isActive,
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/tables/$tableId',
        data: {'tableNumber': tableNumber, 'isActive': isActive},
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.table,
        entityId: '$tableId',
        entityName: tableNumber,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update table');
    }
  }

  Future<void> deleteTable(
    int menuId,
    int tableId, {
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/tables/$tableId',
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.table,
        entityId: '$tableId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete table');
    }
  }
}

final tablesRepositoryProvider = Provider<TablesRepository>((ref) {
  return TablesRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

String sanitizeTableNumberInput(String raw) {
  var t = raw
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp(r'[^a-zA-Z0-9\u0600-\u06FF\s\-_]'), '');
  if (t.length > 50) t = t.substring(0, 50);
  return t;
}

const tableNumberPattern =
    r'^[a-zA-Z0-9\u0600-\u06FF][a-zA-Z0-9\u0600-\u06FF\s\-_]*$';

String? validateTableNumber(String? value, {required String requiredMsg}) {
  if (value == null || value.trim().isEmpty) return requiredMsg;
  final t = value.trim();
  if (t.length > 50) return requiredMsg;
  if (!RegExp(tableNumberPattern).hasMatch(t)) return requiredMsg;
  return null;
}
