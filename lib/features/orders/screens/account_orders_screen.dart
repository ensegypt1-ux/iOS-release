import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/realtime/owner_realtime_providers.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../../menus/data/account_menus_repository.dart';
import '../../menus/models/table_order_detail.dart';
import '../../menus/utils/order_charges.dart';
import '../../menus/utils/scalable_activity_list.dart';
import '../../menus/utils/table_order_utils.dart';
import '../../menus/widgets/owner_order_detail_body.dart';
import '../data/account_orders_repository.dart';

enum _OrdersChannel { table, delivery }

/// Every order across every menu of the account.
///
/// Read-only, like the per-menu order screens. Upstream applies no Pro gate
/// here — it silently drops menus that lack the channel capability — so a free
/// plan sees an explanation on the table tab rather than a lock screen.
class AccountOrdersScreen extends ConsumerStatefulWidget {
  const AccountOrdersScreen({super.key});

  @override
  ConsumerState<AccountOrdersScreen> createState() =>
      _AccountOrdersScreenState();
}

class _AccountOrdersScreenState extends ConsumerState<AccountOrdersScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _entries = <MenuActivityEntry>[];
  final _seenIds = <String>{};
  final _activePool = <MenuActivityEntry>[];

  List<AccountMenu> _menus = const [];

  var _page = 1;
  var _totalPages = 1;
  var _total = 0;
  var _loading = true;
  var _loadingMore = false;
  var _loadMoreError = false;
  var _realtimeRefreshing = false;
  String? _error;
  Timer? _debounce;
  String _debouncedQuery = '';

  _OrdersChannel _channel = _OrdersChannel.table;
  int? _menuFilter;
  OwnerOrdersTab _tab = OwnerOrdersTab.active;
  HistoryDatePreset _historyDatePreset = HistoryDatePreset.last7;
  DateTime? _customFrom;
  DateTime? _customTo;
  String? _historyStatus;

  String get _channelValue =>
      _channel == _OrdersChannel.table ? 'table' : 'delivery';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final next = _searchController.text.trim();
      if (next == _debouncedQuery) return;
      setState(() => _debouncedQuery = next);
      _loadInitial();
    });
  }

  void _onScroll() {
    if (_loadingMore || _loading || _loadMoreError || _page >= _totalPages) {
      return;
    }
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 160) {
      _loadMore();
    }
  }

  ({String? dateFrom, String? dateTo, String? status}) _queryFilters() {
    return resolveOrdersTabQuery(
      tab: _tab,
      historyPreset: _historyDatePreset,
      customFrom: _customFrom,
      customTo: _customTo,
      historyStatus: _historyStatus,
    );
  }

  AccountOrdersRepository get _repo =>
      ref.read(accountOrdersRepositoryProvider);

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _loadMoreError = false;
    });

    final filters = _queryFilters();
    try {
      if (_tab == OwnerOrdersTab.active) {
        final result = await _repo.fetchActiveOrders(
          channel: _channelValue,
          menuId: _menuFilter,
          query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
        );
        if (!mounted) return;
        final slice = _paginateActive(result.page.entries, 1);
        setState(() {
          _menus = result.menus;
          _activePool
            ..clear()
            ..addAll(result.page.entries);
          replaceActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: slice.entries,
          );
          _totalPages = slice.totalPages;
          _total = slice.total;
          _loading = false;
        });
        return;
      }

      final result = await _repo.fetchOrders(
        channel: _channelValue,
        page: 1,
        limit: kOwnerOrdersPageSize,
        menuId: _menuFilter,
        query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
        dateFrom: filters.dateFrom,
        dateTo: filters.dateTo,
        status: filters.status,
      );
      if (!mounted) return;
      setState(() {
        _menus = result.menus;
        _activePool.clear();
        replaceActivityEntries(
          target: _entries,
          seenIds: _seenIds,
          incoming: result.page.entries,
        );
        _totalPages = result.page.totalPages < 1 ? 1 : result.page.totalPages;
        _total = result.page.total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// Silent refetch driven by realtime: keeps rows, scroll and filters.
  Future<void> _refreshFromRealtime() async {
    if (_loading || _realtimeRefreshing) return;
    _realtimeRefreshing = true;

    final filters = _queryFilters();
    try {
      if (_tab == OwnerOrdersTab.active) {
        final result = await _repo.fetchActiveOrders(
          channel: _channelValue,
          menuId: _menuFilter,
          query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
        );
        if (!mounted) return;

        final loadedPages = _page < 1 ? 1 : _page;
        final visible = <MenuActivityEntry>[];
        var totalPages = 1;
        var total = 0;
        for (var page = 1; page <= loadedPages; page++) {
          final slice = _paginateActive(result.page.entries, page);
          visible.addAll(slice.entries);
          totalPages = slice.totalPages;
          total = slice.total;
        }

        setState(() {
          _menus = result.menus;
          _activePool
            ..clear()
            ..addAll(result.page.entries);
          replaceActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: visible,
          );
          _totalPages = totalPages;
          _total = total;
          if (_page > totalPages) _page = totalPages;
        });
        return;
      }

      final result = await _repo.fetchOrders(
        channel: _channelValue,
        page: 1,
        limit: kOwnerOrdersPageSize,
        menuId: _menuFilter,
        query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
        dateFrom: filters.dateFrom,
        dateTo: filters.dateTo,
        status: filters.status,
      );
      if (!mounted) return;
      setState(() {
        _menus = result.menus;
        if (_page <= 1) {
          replaceActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: result.page.entries,
          );
        } else {
          mergeRefreshedActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: result.page.entries,
          );
        }
        _totalPages = result.page.totalPages < 1 ? 1 : result.page.totalPages;
        _total = result.page.total;
      });
    } catch (_) {
      // Keep what is loaded; the next event retries.
    } finally {
      _realtimeRefreshing = false;
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    setState(() {
      _loadingMore = true;
      _loadMoreError = false;
    });
    final nextPage = _page + 1;
    final filters = _queryFilters();
    try {
      if (_tab == OwnerOrdersTab.active) {
        final slice = _paginateActive(_activePool, nextPage);
        if (!mounted) return;
        final added = appendUniqueActivityEntries(
          seenIds: _seenIds,
          incoming: slice.entries,
        );
        setState(() {
          _page = nextPage;
          _totalPages = slice.totalPages;
          _total = slice.total;
          _entries.addAll(added);
          _loadingMore = false;
        });
        return;
      }

      final result = await _repo.fetchOrders(
        channel: _channelValue,
        page: nextPage,
        limit: kOwnerOrdersPageSize,
        menuId: _menuFilter,
        query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
        dateFrom: filters.dateFrom,
        dateTo: filters.dateTo,
        status: filters.status,
      );
      if (!mounted) return;
      final added = appendUniqueActivityEntries(
        seenIds: _seenIds,
        incoming: result.page.entries,
      );
      setState(() {
        _page = nextPage;
        _totalPages = result.page.totalPages < 1 ? 1 : result.page.totalPages;
        if (result.page.total > 0) _total = result.page.total;
        _entries.addAll(added);
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingMore = false;
          _loadMoreError = true;
        });
      }
    }
  }

  MenuActivityPage _paginateActive(List<MenuActivityEntry> pool, int page) {
    final total = pool.length;
    final totalPages = total == 0
        ? 1
        : ((total + kOwnerOrdersPageSize - 1) ~/ kOwnerOrdersPageSize);
    final safePage = page.clamp(1, totalPages);
    final start = (safePage - 1) * kOwnerOrdersPageSize;
    final end = (start + kOwnerOrdersPageSize).clamp(0, total);
    return MenuActivityPage(
      entries: start >= total ? const [] : pool.sublist(start, end),
      totalPages: totalPages,
      page: safePage,
      total: total,
    );
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: _customFrom ?? now.subtract(const Duration(days: 6)),
        end: _customTo ?? now,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _historyDatePreset = HistoryDatePreset.custom;
      _customFrom = picked.start;
      _customTo = picked.end;
    });
    _loadInitial();
  }

  Future<void> _openDetail(MenuActivityEntry entry) async {
    final locale = ref.read(localeProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _AccountOrderDetailSheet(
        entry: entry,
        locale: locale,
        s: AppStrings(locale),
        isDelivery: _channel == _OrdersChannel.delivery,
      ),
    );
  }

  List<MenuActivityEntry> get _visibleEntries {
    final list = List<MenuActivityEntry>.from(_entries);
    sortNewestActivityFirst(list);
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    // No menu ids to name here: the account watcher already holds every room,
    // so any change anywhere is a reason to refetch.
    ref.listen<OwnerAccountOrderSignal>(ownerAnyMenuOrderSignalProvider, (
      previous,
      next,
    ) {
      if (previous != null && previous.epoch == next.epoch) return;
      unawaited(_refreshFromRealtime());
    });

    return OwnerScaffold(
      title: s.t('accountOrdersTitle'),
      showBack: true,
      body: Column(
        children: [
          _buildFilters(context, s, locale),
          Expanded(child: _buildList(context, s, locale)),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context, AppStrings s, String locale) {
    return Padding(
      padding: catalogContentPadding(context).copyWith(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                OwnerFilterChip(
                  label: s.t('tableOrdersTab'),
                  selected: _channel == _OrdersChannel.table,
                  onTap: () => _setChannel(_OrdersChannel.table),
                ),
                OwnerFilterChip(
                  label: s.t('onlineOrdersTab'),
                  selected: _channel == _OrdersChannel.delivery,
                  onTap: () => _setChannel(_OrdersChannel.delivery),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: s.t('tableOrdersSearch'),
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
            ),
          ),
          if (_menus.length > 1) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  OwnerFilterChip(
                    label: s.t('accountOrdersAllMenus'),
                    selected: _menuFilter == null,
                    onTap: () => _setMenuFilter(null),
                  ),
                  for (final menu in _menus)
                    OwnerFilterChip(
                      label: menu.nameFor(locale),
                      selected: _menuFilter == menu.id,
                      onTap: () => _setMenuFilter(menu.id),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tab in OwnerOrdersTab.values)
                  OwnerFilterChip(
                    label: switch (tab) {
                      OwnerOrdersTab.active => s.t('tableOrdersTabActive'),
                      OwnerOrdersTab.completed => s.t('tableOrdersTabCompleted'),
                      OwnerOrdersTab.cancelled => s.t('tableOrdersTabCancelled'),
                      OwnerOrdersTab.history => s.t('tableOrdersTabHistory'),
                    },
                    selected: _tab == tab,
                    onTap: () => _setTab(tab),
                  ),
              ],
            ),
          ),
          if (_tab == OwnerOrdersTab.history) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final preset in HistoryDatePreset.values)
                    OwnerFilterChip(
                      label: switch (preset) {
                        HistoryDatePreset.today => s.t('tableOrdersDateToday'),
                        HistoryDatePreset.yesterday => s.t(
                          'tableOrdersDateYesterday',
                        ),
                        HistoryDatePreset.last7 => s.t('tableOrdersDateLast7'),
                        HistoryDatePreset.last30 => s.t('tableOrdersDateLast30'),
                        HistoryDatePreset.custom => s.t('tableOrdersDateCustom'),
                      },
                      selected: _historyDatePreset == preset,
                      onTap: () {
                        if (preset == HistoryDatePreset.custom) {
                          _pickCustomRange();
                          return;
                        }
                        setState(() => _historyDatePreset = preset);
                        _loadInitial();
                      },
                    ),
                ],
              ),
            ),
            if (_historyDatePreset == HistoryDatePreset.custom &&
                _customFrom != null &&
                _customTo != null) ...[
              const SizedBox(height: 4),
              Text(
                '${s.t('tableOrdersDateFrom')} ${formatYmd(_customFrom!)}'
                ' · ${s.t('tableOrdersDateTo')} ${formatYmd(_customTo!)}',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            s
                .t('tableOrdersResultCount')
                .replaceAll('{count}', '${_total > 0 ? _total : _entries.length}'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _setChannel(_OrdersChannel channel) {
    if (_channel == channel) return;
    setState(() {
      _channel = channel;
      _menuFilter = null;
      _menus = const [];
    });
    _loadInitial();
  }

  void _setMenuFilter(int? menuId) {
    if (_menuFilter == menuId) return;
    setState(() => _menuFilter = menuId);
    _loadInitial();
  }

  void _setTab(OwnerOrdersTab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      if (tab != OwnerOrdersTab.history) _historyStatus = null;
    });
    _loadInitial();
  }

  Widget _buildList(BuildContext context, AppStrings s, String locale) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadInitial, child: Text(s.t('retry'))),
            ],
          ),
        ),
      );
    }

    final visible = _visibleEntries;
    if (visible.isEmpty) {
      return _buildEmpty(context, s);
    }

    final footerCount = (_loadingMore || _loadMoreError) ? 1 : 0;

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: catalogContentPadding(context).copyWith(bottom: 24),
        itemCount: visible.length + footerCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index >= visible.length) {
            return OwnerListFooter(
              loadingMore: _loadingMore,
              loadMoreError: _loadMoreError,
              errorLabel: s.t('tableOrdersLoadMoreError'),
              retryLabel: s.t('retry'),
              onRetry: _loadMore,
            );
          }
          return _AccountOrderCard(
            entry: visible[index],
            locale: locale,
            s: s,
            isDelivery: _channel == _OrdersChannel.delivery,
            onTap: () => _openDetail(visible[index]),
          );
        },
      ),
    );
  }

  /// A free plan gets no table menus back at all, which reads as "no orders"
  /// unless the capability is spelled out.
  Widget _buildEmpty(BuildContext context, AppStrings s) {
    final tableLocked = _channel == _OrdersChannel.table && _menus.isEmpty;
    // The subscription screen is menu-scoped; any owned menu opens the plan.
    final upgradeMenus = ref.read(accountMenusProvider).asData?.value ?? const [];
    final message = _debouncedQuery.isNotEmpty
        ? s.t('tableOrdersNoSearchResults')
        : tableLocked
        ? s.t('accountOrdersTableLocked')
        : _channel == _OrdersChannel.delivery
        ? s.t('accountOrdersDeliveryEmpty')
        : s.t('accountOrdersEmpty');

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.35,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    if (tableLocked &&
                        _debouncedQuery.isEmpty &&
                        upgradeMenus.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => navigateToProSubscription(
                          context,
                          menuId: upgradeMenus.first.id,
                        ),
                        child: Text(s.t('proUpgradeTitle')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountOrderCard extends StatelessWidget {
  const _AccountOrderCard({
    required this.entry,
    required this.locale,
    required this.s,
    required this.isDelivery,
    required this.onTap,
  });

  final MenuActivityEntry entry;
  final String locale;
  final AppStrings s;
  final bool isDelivery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = resolveListEntryStatus(
      actionDetails: entry.actionDetails,
      orderStatus: entry.status,
    );
    final colors = orderStatusColors(status);
    final accent = isDelivery
        ? const Color(0xFF059669)
        : AppColors.accentPurple;
    final menuName = entry.menuNameFor(locale);
    final timeLabel = () {
      final dt = DateTime.tryParse(entry.createdAt);
      if (dt == null) return entry.createdAt;
      return DateFormat.jm(locale).format(dt.toLocal());
    }();

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${s.t('orderIdLabel')} #${entry.orderId ?? entry.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.bg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        orderStatusLabel(status, locale),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.fg,
                        ),
                      ),
                    ),
                  ],
                ),
                if (menuName != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      menuName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (entry.tableNumber?.trim().isNotEmpty == true)
                      Text(
                        '${s.t('tableLabel')} ${entry.tableNumber}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    if (entry.tableNumber?.trim().isNotEmpty == true &&
                        entry.customerName?.trim().isNotEmpty == true)
                      Text(
                        ' · ',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    if (entry.customerName?.trim().isNotEmpty == true)
                      Expanded(
                        child: Text(
                          entry.customerName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${s.t('itemsLabel')}: ${entry.itemsCount}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Spacer(),
                    if (entry.totalPrice != null)
                      Text(
                        formatOrderMoney(
                          resolveChargesForActivityEntry(entry).grandTotal,
                          currencySuffix: s.t('currencyEgp'),
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountOrderDetailSheet extends ConsumerStatefulWidget {
  const _AccountOrderDetailSheet({
    required this.entry,
    required this.locale,
    required this.s,
    required this.isDelivery,
  });

  final MenuActivityEntry entry;
  final String locale;
  final AppStrings s;
  final bool isDelivery;

  @override
  ConsumerState<_AccountOrderDetailSheet> createState() =>
      _AccountOrderDetailSheetState();
}

class _AccountOrderDetailSheetState
    extends ConsumerState<_AccountOrderDetailSheet> {
  TableOrderDetail? _detail;
  bool _loading = true;
  bool _reloading = false;
  String? _error;
  String _status = 'pending';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _reload() async {
    if (_loading || _reloading) return;
    _reloading = true;
    try {
      await _load();
    } finally {
      _reloading = false;
    }
  }

  Future<void> _load() async {
    try {
      final detail = await ref
          .read(accountOrdersRepositoryProvider)
          .fetchOrderDetail(widget.entry.numericId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _status = resolveListEntryStatus(
          actionDetails: detail.actions
              .map((a) => {'status': a.status})
              .toList(),
          orderStatus: detail.orderStatus,
        );
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final menuId = widget.entry.menuId;
    if (menuId != null) {
      ref.listen<OwnerOrderSignal>(ownerOrderSignalProvider(menuId), (
        previous,
        next,
      ) {
        if (previous != null && previous.epoch == next.epoch) return;
        if (next.changedOrderId != widget.entry.numericId) return;
        unawaited(_reload());
      });
    }

    final detail = _detail;
    final zoneLabel = detail == null || !widget.isDelivery
        ? null
        : deliveryGovernorateLabel(
            locale: widget.locale,
            governorateNameAr: detail.governorateNameAr,
            governorateNameEn: detail.governorateNameEn,
          );
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.45,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottom),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.s.t('tableOrdersDetailsTitle'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (widget.entry.menuNameFor(widget.locale) != null)
                          Text(
                            widget.entry.menuNameFor(widget.locale)!,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : detail == null
                    ? Center(child: Text(widget.s.t('accountOrdersEmpty')))
                    : SingleChildScrollView(
                        controller: scrollController,
                        child: OwnerOrderDetailBody(
                          detail: detail,
                          status: _status,
                          s: widget.s,
                          locale: widget.locale,
                          currencySuffix: widget.s.t('currencyEgp'),
                          accent: widget.isDelivery
                              ? const Color(0xFF059669)
                              : AppColors.accentPurple,
                          showDeliveryFields: widget.isDelivery,
                          zoneLabel: zoneLabel,
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
