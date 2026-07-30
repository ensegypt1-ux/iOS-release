import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu_analytics.dart';

class MenuAnalyticsRepository {
  MenuAnalyticsRepository(this._client);

  final OwnerApiClient _client;

  Future<MenuAnalyticsResponse> fetchAnalytics({
    required int menuId,
    required String period,
    String? currency,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/analytics',
        queryParameters: {'period': period},
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        return MenuAnalyticsResponse.empty(
          period: period,
          currency: currency ?? 'SAR',
        );
      }
      return MenuAnalyticsResponse.fromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return MenuAnalyticsResponse.empty(
          period: period,
          currency: currency ?? 'SAR',
        );
      }
      _client.throwApi(e, fallback: 'Failed to load analytics');
    }
  }

  Future<List<MenuAnalyticsRankedItem>> fetchTopOrderedFromActivity({
    required int menuId,
    int limit = 5,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/activity-logs',
        queryParameters: {'page': 1, 'limit': 100},
      );
      final data = response.data ?? {};
      final rawEntries =
          (data['entries'] as List? ?? data['calls'] as List? ?? [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
      final counts = <int, ({int id, String name, int count})>{};

      for (final entry in rawEntries) {
        if (!_rawEntryHasStaffConfirmation(entry)) continue;
        final items = entry['items'] as List? ?? [];
        for (final rawItem in items) {
          if (rawItem is! Map) continue;
          final item = Map<String, dynamic>.from(rawItem);
          final menuItemId = (item['menuItemId'] as num?)?.toInt() ?? 0;
          if (menuItemId <= 0) continue;
          final name = item['name']?.toString() ?? '—';
          final qty = (item['quantity'] as num?)?.toInt();
          final quantity = qty != null && qty > 0 ? qty : 1;
          final existing = counts[menuItemId];
          if (existing != null) {
            counts[menuItemId] = (
              id: existing.id,
              name: existing.name,
              count: existing.count + quantity,
            );
          } else {
            counts[menuItemId] = (id: menuItemId, name: name, count: quantity);
          }
        }
      }

      final ranked = counts.values.toList()
        ..sort((a, b) => b.count.compareTo(a.count));

      return ranked
          .take(limit)
          .map(
            (item) => MenuAnalyticsRankedItem(
              id: item.id,
              label: item.name,
              count: item.count,
            ),
          )
          .toList();
    } on DioException {
      return const [];
    }
  }

  bool _rawEntryHasStaffConfirmation(Map<String, dynamic> entry) {
    if (entry['lastAction']?.toString() == 'TABLE_CALL_CONFIRMED') return true;
    final details = entry['actionDetails'] as List? ?? [];
    for (final raw in details) {
      if (raw is! Map) continue;
      final status = Map<String, dynamic>.from(raw)['status']?.toString() ?? '';
      if (status.toLowerCase() == 'confirmed') return true;
    }
    return false;
  }
}

final menuAnalyticsRepositoryProvider = Provider<MenuAnalyticsRepository>((
  ref,
) {
  return MenuAnalyticsRepository(ref.watch(apiClientProvider));
});
