import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu_activity.dart';
import '../models/table_order_detail.dart';
import '../utils/table_order_utils.dart';
import 'menu_activity_aggregator.dart';
import 'menu_activity_local_store.dart';
import 'menu_activity_merge.dart';
import 'menu_activity_recorder_provider.dart';
import 'staff_repository.dart';
import 'tables_repository.dart';

class ActivityRepository {
  ActivityRepository(
    this._client,
    this._aggregator,
    this._recorder,
  );

  final OwnerApiClient _client;
  final MenuActivityAggregator _aggregator;
  final MenuActivityRecorder _recorder;

  Future<MenuActivityPage> fetchAggregatedActivityLogs({
    required int menuId,
    required String locale,
    int page = 1,
    int limit = 20,
    String? query,
    bool includeProSources = true,
  }) async {
    final strings = AppStrings(locale);
    final labels = menuActivityLabelsFromStrings(strings);

    final localEvents = await _recorder.eventsForMenu(menuId);
    final localEntries = localEvents
        .map((e) => menuActivityEntryFromLocal(e, strings))
        .toList();
    final entityKeys = localEntityKeys(localEvents);

    List<MenuActivityEntry> remoteEntries = [];
    if (includeProSources) {
      try {
        final remote = await fetchActivityLogs(
          menuId: menuId,
          page: 1,
          limit: 200,
          query: query,
        );
        remoteEntries = remote.entries;
      } catch (_) {
        // Table orders are optional when API returns empty or fails.
      }
    }

    final backfillPage = await _aggregator.fetchAggregated(
      menuId: menuId,
      locale: locale,
      labels: labels,
      page: 1,
      limit: 500,
      query: null,
      includeProSources: includeProSources,
    );

    var merged = mergeActivityEntries(
      local: localEntries,
      remote: remoteEntries,
      backfill: backfillPage.entries,
      localEntityKeys: entityKeys,
    );

    merged = _filterEntries(merged, query);
    return paginateActivityEntries(entries: merged, page: page, limit: limit);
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

  Future<MenuActivityPage> fetchActivityLogs({
    required int menuId,
    int page = 1,
    int limit = 20,
    String? query,
    String? channel,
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
        },
      );
      return MenuActivityPage.fromJson(response.data ?? {});
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load activity');
    }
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

  /// POST `/owner/menus/:menuId/activity-logs/:entryId/actions` — web `postTableOrderAction`.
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
}

final menuActivityAggregatorProvider = Provider<MenuActivityAggregator>((ref) {
  return MenuActivityAggregator(
    ref.watch(apiClientProvider),
    ref.watch(staffRepositoryProvider),
    ref.watch(tablesRepositoryProvider),
  );
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityAggregatorProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});
