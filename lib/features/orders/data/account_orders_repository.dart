import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu_activity.dart';
import '../../menus/data/account_menus_repository.dart';
import '../../menus/models/table_order_detail.dart';
import '../../menus/utils/scalable_activity_list.dart';

/// One page of the account-wide list, plus the menus it was drawn from.
///
/// The menu list is part of the response, so the filter never needs a second
/// request — and it already excludes menus the channel is not available on.
class AccountOrdersPage {
  const AccountOrdersPage({
    required this.page,
    this.menus = const [],
  });

  final MenuActivityPage page;
  final List<AccountMenu> menus;
}

/// Read-only account-wide orders (`dashboard/orders`).
///
/// Actions stay on the per-menu route: this surface mirrors the per-menu order
/// screens, which never post actions either.
class AccountOrdersRepository {
  AccountOrdersRepository(this._client);

  final OwnerApiClient _client;

  static const _basePath = '/owner/dashboard/orders';

  Future<AccountOrdersPage> fetchOrders({
    required String channel,
    int page = 1,
    int limit = 15,
    int? menuId,
    String? query,
    String? dateFrom,
    String? dateTo,
    String? status,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        _basePath,
        queryParameters: {
          'channel': channel,
          'page': page,
          'limit': limit,
          if (menuId != null && menuId > 0) 'menuId': menuId,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          if (dateFrom != null && dateFrom.trim().isNotEmpty)
            'dateFrom': dateFrom.trim(),
          if (dateTo != null && dateTo.trim().isNotEmpty)
            'dateTo': dateTo.trim(),
          if (status != null && status.trim().isNotEmpty)
            'status': status.trim(),
        },
      );
      final data = response.data ?? const <String, dynamic>{};
      final menus = (data['menus'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => AccountMenu.fromJson(Map<String, dynamic>.from(e)))
          .whereType<AccountMenu>()
          .toList();
      return AccountOrdersPage(
        page: MenuActivityPage.fromJson(data),
        menus: menus,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load orders');
    }
  }

  /// Active tab: upstream takes one status at a time, so pending, confirmed and
  /// prepared are fetched separately and merged, exactly as the per-menu screen
  /// does. Capped at [_activeMaxPages] per status because this spans every menu
  /// of the account.
  Future<AccountOrdersPage> fetchActiveOrders({
    required String channel,
    int? menuId,
    String? query,
    int pageSize = 50,
  }) async {
    final results = await Future.wait(
      kActiveOrderStatusList.map((status) async {
        final collected = <MenuActivityEntry>[];
        var menus = const <AccountMenu>[];
        var page = 1;
        var totalPages = 1;
        while (page <= totalPages && page <= _activeMaxPages) {
          final result = await fetchOrders(
            channel: channel,
            page: page,
            limit: pageSize,
            menuId: menuId,
            query: query,
            status: status,
          );
          totalPages = result.page.totalPages < 1 ? 1 : result.page.totalPages;
          collected.addAll(result.page.entries);
          if (result.menus.isNotEmpty) menus = result.menus;
          page++;
        }
        return (entries: collected, menus: menus);
      }),
    );

    final seen = <String>{};
    final merged = <MenuActivityEntry>[];
    var menus = const <AccountMenu>[];
    for (final result in results) {
      if (result.menus.isNotEmpty) menus = result.menus;
      for (final entry in result.entries) {
        if (seen.add(activityEntryKey(entry))) merged.add(entry);
      }
    }
    sortNewestActivityFirst(merged);

    return AccountOrdersPage(
      page: MenuActivityPage(
        entries: merged,
        totalPages: 1,
        page: 1,
        total: merged.length,
      ),
      menus: menus,
    );
  }

  static const _activeMaxPages = 5;

  /// The owning menu is resolved upstream from the log id.
  Future<TableOrderDetail> fetchOrderDetail(int entryId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '$_basePath/$entryId',
      );
      final data = response.data ?? const <String, dynamic>{};
      final entry = data['entry'] is Map
          ? Map<String, dynamic>.from(data['entry'] as Map)
          : data;
      return TableOrderDetail.fromJson(entry);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load order details');
    }
  }
}

final accountOrdersRepositoryProvider = Provider<AccountOrdersRepository>((ref) {
  return AccountOrdersRepository(ref.watch(apiClientProvider));
});
