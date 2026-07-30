import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';
import '../../../shared/models/menu_activity.dart';
import '../models/table_order_detail.dart';
import '../utils/scalable_activity_list.dart';
import '../utils/table_order_utils.dart';
import 'menu_activity_local_store.dart';
import 'menu_activity_merge.dart';
import 'menu_activity_recorder_provider.dart';

class ActivityRepository {
  ActivityRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  /// Server-paged **audit** activity for Owner Activity Log / hub preview.
  ///
  /// Uses `GET /owner/menus/:menuId/audit-logs` (same source as the web
  /// dashboard activity log). Page 1 optionally overlays local recorder
  /// events that fall inside [dateFrom]/[dateTo] and match [query].
  /// Later pages are remote-only.
  ///
  /// [channel] is ignored (audit logs are not order-channel scoped).
  Future<MenuActivityPage> fetchPagedActivityLogs({
    required int menuId,
    required String locale,
    int page = 1,
    int limit = 20,
    String? query,
    String? channel,
    String? dateFrom,
    String? dateTo,
    bool includeLocal = true,
  }) async {
    final remote = await fetchAuditLogs(
      menuId: menuId,
      locale: locale,
      page: page,
      limit: limit,
      query: query,
    );

    if (page != 1 || !includeLocal) {
      return remote;
    }

    final strings = AppStrings(locale);
    final from = DateTime.tryParse(dateFrom ?? '');
    final to = DateTime.tryParse(dateTo ?? '');
    final fromDay = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    final toDay = to == null ? null : DateTime(to.year, to.month, to.day);

    final localEvents = await _recorder.eventsForMenu(menuId);
    final localEntries = localEvents
        .map((e) => menuActivityEntryFromLocal(e, strings))
        .where((entry) {
          if (fromDay == null || toDay == null) return true;
          final dt = parseFlexibleDateTime(entry.createdAt);
          if (dt == null) return false;
          final day = DateTime(dt.year, dt.month, dt.day);
          if (day.isBefore(fromDay) || day.isAfter(toDay)) return false;
          return true;
        })
        .toList();

    final filteredLocal = _filterEntries(localEntries, query);
    final seen = <String>{};
    final merged = <MenuActivityEntry>[];
    for (final entry in [...filteredLocal, ...remote.entries]) {
      final key = entry.id.isNotEmpty
          ? entry.id
          : '${entry.orderId}_${entry.createdAt}_${entry.actionType}';
      if (seen.add(key)) merged.add(entry);
    }
    merged.sort((a, b) {
      final at = parseFlexibleDateTime(a.createdAt)?.millisecondsSinceEpoch ?? 0;
      final bt = parseFlexibleDateTime(b.createdAt)?.millisecondsSinceEpoch ?? 0;
      return bt.compareTo(at);
    });

    return MenuActivityPage(
      entries: merged.take(limit).toList(),
      totalPages: remote.totalPages < 1 ? 1 : remote.totalPages,
      page: remote.page,
      total: remote.total,
    );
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
        entry.userName,
        entry.orderId,
      ].whereType<String>().join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  /// Owner menu audit trail — matches web dashboard Activity Log source.
  Future<MenuActivityPage> fetchAuditLogs({
    required int menuId,
    required String locale,
    int page = 1,
    int limit = 20,
    String? query,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/audit-logs',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
      return MenuActivityPage.fromJson(response.data ?? {}, locale: locale);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load activity');
    }
  }

  /// Order / table-call activity (table & online order screens).
  Future<MenuActivityPage> fetchActivityLogs({
    required int menuId,
    int page = 1,
    int limit = 20,
    String? query,
    String? channel,
    String? dateFrom,
    String? dateTo,
    String? status,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/activity-logs',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (channel != null && channel.trim().isNotEmpty)
            'channel': channel.trim(),
          if (dateFrom != null && dateFrom.trim().isNotEmpty)
            'dateFrom': dateFrom.trim(),
          if (dateTo != null && dateTo.trim().isNotEmpty)
            'dateTo': dateTo.trim(),
          if (status != null && status.trim().isNotEmpty)
            'status': status.trim(),
        },
      );
      return MenuActivityPage.fromJson(response.data ?? {});
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load activity');
    }
  }

  /// Active tab: server only accepts one status, so fetch pending / confirmed /
  /// prepared separately (no date window unless provided) and merge.
  Future<List<MenuActivityEntry>> fetchActiveOrderEntries({
    required int menuId,
    String? query,
    String? channel,
    String? dateFrom,
    String? dateTo,
    int pageSize = 50,
  }) async {
    final perStatus = await Future.wait(
      kActiveOrderStatusList.map((status) async {
        final collected = <MenuActivityEntry>[];
        var page = 1;
        var totalPages = 1;
        while (page <= totalPages && page <= kActiveOrdersMaxPagesPerStatus) {
          final result = await fetchActivityLogs(
            menuId: menuId,
            page: page,
            limit: pageSize,
            query: query,
            channel: channel,
            dateFrom: dateFrom,
            dateTo: dateTo,
            status: status,
          );
          totalPages = result.totalPages < 1 ? 1 : result.totalPages;
          collected.addAll(result.entries);
          page++;
        }
        return collected;
      }),
    );

    final seen = <String>{};
    final merged = <MenuActivityEntry>[];
    for (final list in perStatus) {
      for (final entry in list) {
        final key = entry.id.isNotEmpty
            ? entry.id
            : '${entry.orderId}_${entry.createdAt}_${entry.actionType}';
        if (seen.add(key)) {
          merged.add(entry);
        }
      }
    }

    sortNewestActivityFirst(merged);
    return merged;
  }

  /// Client-side page slice over a pre-merged Active pool.
  static MenuActivityPage paginateEntries({
    required List<MenuActivityEntry> entries,
    required int page,
    required int limit,
  }) {
    final safeLimit = limit < 1 ? 15 : limit;
    final total = entries.length;
    final totalPages = total == 0 ? 1 : ((total + safeLimit - 1) ~/ safeLimit);
    final safePage = page.clamp(1, totalPages);
    final start = (safePage - 1) * safeLimit;
    final end = (start + safeLimit).clamp(0, total);
    return MenuActivityPage(
      entries: start >= total ? const [] : entries.sublist(start, end),
      totalPages: totalPages,
      page: safePage,
      total: total,
    );
  }

  Future<TableOrderDetail> fetchOrderDetail({
    required int menuId,
    required int entryId,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/activity-logs/$entryId',
      );
      final data = response.data ?? {};
      final entry = data['entry'] is Map
          ? Map<String, dynamic>.from(data['entry'] as Map)
          : data;
      return TableOrderDetail.fromJson(entry);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load order details');
    }
  }

  /// POST `/owner/menus/:menuId/activity-logs/:entryId/actions`
  Future<String?> postOrderAction({
    required int menuId,
    required int entryId,
    required String action,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/activity-logs/$entryId/actions',
        data: {'action': action},
      );
      final data = response.data ?? {};
      final raw = data['status']?.toString().trim().toLowerCase();
      const valid = {
        'pending',
        'confirmed',
        'cancelled',
        'prepared',
        'delivered',
      };
      if (raw != null && valid.contains(raw)) return raw;
      return orderStatusFromAction(action);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update order');
    }
  }

  /// PATCH `/owner/menus/:menuId/activity-logs/:entryId/items`
  Future<TableOrderItemsUpdateResult> patchOrderItems({
    required int menuId,
    required int entryId,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final response = await _client.patch<Map<String, dynamic>>(
        '/owner/menus/$menuId/activity-logs/$entryId/items',
        data: {'items': items},
      );
      final data = response.data ?? {};
      final itemsRaw = data['items'];
      return TableOrderItemsUpdateResult(
        items: itemsRaw is List
            ? itemsRaw
                  .whereType<Map>()
                  .map(
                    (e) =>
                        TableOrderItem.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList()
            : const [],
        orderTotal: (data['orderTotal'] as num?)?.toDouble(),
        status: data['status']?.toString(),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update order items');
    }
  }
}

class TableOrderItemsUpdateResult {
  const TableOrderItemsUpdateResult({
    required this.items,
    this.orderTotal,
    this.status,
  });

  final List<TableOrderItem> items;
  final double? orderTotal;
  final String? status;
}

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});
