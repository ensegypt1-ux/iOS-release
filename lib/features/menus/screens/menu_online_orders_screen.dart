import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/realtime/owner_realtime_providers.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/activity_repository.dart';
import '../models/table_order_detail.dart';
import '../utils/order_charges.dart';
import '../utils/scalable_activity_list.dart';
import '../utils/table_order_utils.dart';
import '../widgets/owner_order_detail_body.dart';

/// Online / delivery orders — Owner read-only monitoring (no operational actions).
class MenuOnlineOrdersScreen extends ConsumerStatefulWidget {
  const MenuOnlineOrdersScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuOnlineOrdersScreen> createState() =>
      _MenuOnlineOrdersScreenState();
}

class _MenuOnlineOrdersScreenState extends ConsumerState<MenuOnlineOrdersScreen>
    with SingleTickerProviderStateMixin {
  static const _accent = Color(0xFF059669);

  late final TabController _tabController;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _entries = <MenuActivityEntry>[];
  final _seenIds = <String>{};
  final _activePool = <MenuActivityEntry>[];

  var _page = 1;
  var _totalPages = 1;
  var _total = 0;
  var _loading = true;
  var _loadingMore = false;
  var _loadMoreError = false;
  var _realtimeRefreshing = false;
  String? _error;
  String? _menuCurrency;
  Timer? _debounce;
  String _debouncedQuery = '';

  OwnerOrdersTab _tab = OwnerOrdersTab.active;
  HistoryDatePreset _historyDatePreset = HistoryDatePreset.last7;
  DateTime? _customFrom;
  DateTime? _customTo;
  String? _historyStatus;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (mounted) {
        setState(() => _menuCurrency = detail.menu.currency);
      }
    } catch (_) {
      // Currency is optional for display.
    }
    await _loadInitial();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final next = OwnerOrdersTab.values[_tabController.index];
    if (next == _tab) return;
    setState(() {
      _tab = next;
      if (_tab != OwnerOrdersTab.history) {
        _historyStatus = null;
      }
    });
    _loadInitial();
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

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadMoreError = false;
      _page = 1;
      _totalPages = 1;
      _total = 0;
      _entries.clear();
      _seenIds.clear();
      _activePool.clear();
    });

    final filters = _queryFilters();
    try {
      if (_tab == OwnerOrdersTab.active) {
        final pool = await ref
            .read(activityRepositoryProvider)
            .fetchActiveOrderEntries(
              menuId: widget.menuId,
              query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
              channel: 'delivery',
              dateFrom: filters.dateFrom,
              dateTo: filters.dateTo,
            );
        if (!mounted) return;
        final page = ActivityRepository.paginateEntries(
          entries: pool,
          page: 1,
          limit: kOwnerOrdersPageSize,
        );
        final added = appendUniqueActivityEntries(
          seenIds: _seenIds,
          incoming: page.entries,
        );
        setState(() {
          _activePool
            ..clear()
            ..addAll(pool);
          _entries.addAll(added);
          _page = 1;
          _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
          _total = page.total;
          _loading = false;
        });
        return;
      }

      final page = await ref
          .read(activityRepositoryProvider)
          .fetchActivityLogs(
            menuId: widget.menuId,
            page: 1,
            limit: kOwnerOrdersPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'delivery',
            dateFrom: filters.dateFrom,
            dateTo: filters.dateTo,
            status: filters.status,
          );
      if (!mounted) return;
      final added = appendUniqueActivityEntries(
        seenIds: _seenIds,
        incoming: page.entries,
      );
      setState(() {
        _entries.addAll(added);
        _page = 1;
        _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
        _total = page.total;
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

  /// Silent refetch driven by socket/FCM events. Delivery orders arrive as
  /// `menu:activity_updated` and delivery-type `staff:table_call`, so the same
  /// signals refresh this screen.
  Future<void> _refreshFromRealtime() async {
    if (_loading || _realtimeRefreshing) return;
    _realtimeRefreshing = true;

    final filters = _queryFilters();
    try {
      if (_tab == OwnerOrdersTab.active) {
        final pool = await ref
            .read(activityRepositoryProvider)
            .fetchActiveOrderEntries(
              menuId: widget.menuId,
              query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
              channel: 'delivery',
              dateFrom: filters.dateFrom,
              dateTo: filters.dateTo,
            );
        if (!mounted) return;

        final loadedPages = _page < 1 ? 1 : _page;
        final visible = <MenuActivityEntry>[];
        var totalPages = 1;
        var total = 0;
        for (var page = 1; page <= loadedPages; page++) {
          final slice = ActivityRepository.paginateEntries(
            entries: pool,
            page: page,
            limit: kOwnerOrdersPageSize,
          );
          visible.addAll(slice.entries);
          totalPages = slice.totalPages < 1 ? 1 : slice.totalPages;
          total = slice.total;
        }

        setState(() {
          _activePool
            ..clear()
            ..addAll(pool);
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

      final page = await ref
          .read(activityRepositoryProvider)
          .fetchActivityLogs(
            menuId: widget.menuId,
            page: 1,
            limit: kOwnerOrdersPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'delivery',
            dateFrom: filters.dateFrom,
            dateTo: filters.dateTo,
            status: filters.status,
          );
      if (!mounted) return;

      setState(() {
        if (_page <= 1) {
          replaceActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: page.entries,
          );
        } else {
          mergeRefreshedActivityEntries(
            target: _entries,
            seenIds: _seenIds,
            incoming: page.entries,
          );
        }
        _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
        _total = page.total;
      });
    } catch (_) {
      // Keep the currently loaded data; the next event retries.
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
        final page = ActivityRepository.paginateEntries(
          entries: _activePool,
          page: nextPage,
          limit: kOwnerOrdersPageSize,
        );
        if (!mounted) return;
        final added = appendUniqueActivityEntries(
          seenIds: _seenIds,
          incoming: page.entries,
        );
        setState(() {
          _page = nextPage;
          _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
          _total = page.total;
          _entries.addAll(added);
          _loadingMore = false;
        });
        return;
      }

      final page = await ref
          .read(activityRepositoryProvider)
          .fetchActivityLogs(
            menuId: widget.menuId,
            page: nextPage,
            limit: kOwnerOrdersPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'delivery',
            dateFrom: filters.dateFrom,
            dateTo: filters.dateTo,
            status: filters.status,
          );
      if (!mounted) return;
      final added = appendUniqueActivityEntries(
        seenIds: _seenIds,
        incoming: page.entries,
      );
      setState(() {
        _page = nextPage;
        _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
        if (page.total > 0) _total = page.total;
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

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final initial = DateTimeRange(
      start: _customFrom ?? now.subtract(const Duration(days: 6)),
      end: _customTo ?? now,
    );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      initialDateRange: initial,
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
    final s = AppStrings(locale);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _DeliveryOrderDetailSheet(
        menuId: widget.menuId,
        entry: entry,
        entryId: entry.numericId,
        locale: locale,
        s: s,
        currency: _menuCurrency ?? '',
      ),
    );
  }

  List<MenuActivityEntry> get _visibleEntries {
    final list = List<MenuActivityEntry>.from(_entries);
    sortNewestActivityFirst(list);
    return list;
  }

  int get _displayCount {
    if (_total > 0) return _total;
    return _visibleEntries.length;
  }

  String _formatCurrency(num? value) {
    final currency = _menuCurrency?.trim();
    final suffix = (currency != null && currency.isNotEmpty)
        ? currency
        : AppStrings(ref.read(localeProvider)).t('currencyEgp');
    return formatOrderMoney(value, currencySuffix: suffix);
  }

  String _formatEntryTotal(MenuActivityEntry entry) {
    final charges = resolveChargesForActivityEntry(entry);
    return _formatCurrency(charges.grandTotal);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    // Keeps this menu subscribed to live order activity while the screen lives.
    ref.watch(ownerRealtimeMenuProvider(widget.menuId));
    ref.listen<OwnerOrderSignal>(ownerOrderSignalProvider(widget.menuId), (
      previous,
      next,
    ) {
      if (previous != null && previous.epoch == next.epoch) return;
      unawaited(_refreshFromRealtime());
    });

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('onlineOrdersTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _loadInitial,
      appBarBottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabs: [
          Tab(text: s.t('tableOrdersTabActive')),
          Tab(text: s.t('tableOrdersTabCompleted')),
          Tab(text: s.t('tableOrdersTabCancelled')),
          Tab(text: s.t('tableOrdersTabHistory')),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: catalogContentPadding(context).copyWith(top: 8, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: s.t('onlineOrdersSearch'),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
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
                              HistoryDatePreset.today => s.t(
                                'tableOrdersDateToday',
                              ),
                              HistoryDatePreset.yesterday => s.t(
                                'tableOrdersDateYesterday',
                              ),
                              HistoryDatePreset.last7 => s.t(
                                'tableOrdersDateLast7',
                              ),
                              HistoryDatePreset.last30 => s.t(
                                'tableOrdersDateLast30',
                              ),
                              HistoryDatePreset.custom => s.t(
                                'tableOrdersDateCustom',
                              ),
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
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        OwnerFilterChip(
                          label: s.t('filterAll'),
                          selected: _historyStatus == null,
                          onTap: () {
                            setState(() => _historyStatus = null);
                            _loadInitial();
                          },
                        ),
                        for (final status in const [
                          'pending',
                          'confirmed',
                          'prepared',
                          'delivered',
                          'cancelled',
                        ])
                          OwnerFilterChip(
                            label: orderStatusLabel(status, locale),
                            selected: _historyStatus == status,
                            onTap: () {
                              setState(() => _historyStatus = status);
                              _loadInitial();
                            },
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  s
                      .t('tableOrdersResultCount')
                      .replaceAll('{count}', '$_displayCount'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildList(context, s, locale)),
        ],
      ),
    );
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
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.35,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  _debouncedQuery.isNotEmpty
                      ? s.t('onlineOrdersNoSearchResults')
                      : s.t('onlineOrdersEmpty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final footerCount = (_loadingMore || _loadMoreError) ? 1 : 0;

    return ListView.separated(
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
        return _DeliveryOrderCard(
          entry: visible[index],
          s: s,
          locale: locale,
          formatEntryTotal: _formatEntryTotal,
          onTap: () => _openDetail(visible[index]),
        );
      },
    );
  }
}

class _DeliveryOrderCard extends StatelessWidget {
  const _DeliveryOrderCard({
    required this.entry,
    required this.s,
    required this.locale,
    required this.formatEntryTotal,
    required this.onTap,
  });

  final MenuActivityEntry entry;
  final AppStrings s;
  final String locale;
  final String Function(MenuActivityEntry) formatEntryTotal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = resolveListEntryStatus(
      actionDetails: entry.actionDetails,
      orderStatus: entry.status,
    );
    final colors = orderStatusColors(status);
    final time = resolveEntryTime(entry.actionDetails) ?? entry.createdAt;
    final timeLabel = () {
      final dt = DateTime.tryParse(time);
      if (dt == null) return time;
      return DateFormat.jm(locale).format(dt.toLocal());
    }();
    final zoneLabel = deliveryGovernorateLabel(
      locale: locale,
      governorateNameAr: entry.governorateNameAr,
      governorateNameEn: entry.governorateNameEn,
    );
    final subtitleParts = <String>[
      if (entry.customerName?.trim().isNotEmpty == true)
        entry.customerName!.trim(),
      if (entry.customerPhone?.trim().isNotEmpty == true)
        entry.customerPhone!.trim(),
      if (zoneLabel != null) zoneLabel,
    ];

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _MenuOnlineOrdersScreenState._accent.withValues(
                alpha: 0.25,
              ),
            ),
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
                        '${s.t('onlineOrdersColOrderId')} #${entry.orderId ?? entry.id}',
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
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${s.t('itemsLabel')}: ${entry.itemsCount}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const Spacer(),
                    Text(
                      formatEntryTotal(entry),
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

class _DeliveryOrderDetailSheet extends ConsumerStatefulWidget {
  const _DeliveryOrderDetailSheet({
    required this.menuId,
    required this.entry,
    required this.entryId,
    required this.locale,
    required this.s,
    required this.currency,
  });

  final int menuId;
  final MenuActivityEntry entry;
  final int entryId;
  final String locale;
  final AppStrings s;
  final String currency;

  @override
  ConsumerState<_DeliveryOrderDetailSheet> createState() =>
      _DeliveryOrderDetailSheetState();
}

class _DeliveryOrderDetailSheetState
    extends ConsumerState<_DeliveryOrderDetailSheet> {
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

  /// Silent reload when the open order changes server-side.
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
          .read(activityRepositoryProvider)
          .fetchOrderDetail(menuId: widget.menuId, entryId: widget.entryId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _status = resolveListEntryStatus(
          actionDetails: widget.entry.actionDetails,
          orderStatus: detail.orderStatus ?? widget.entry.status,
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

  String get _currencySuffix {
    final currency = widget.currency.trim();
    if (currency.isNotEmpty) return currency;
    return widget.s.t('currencyEgp');
  }

  String? _formatTimestamp(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat.yMMMd(widget.locale).add_jm().format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<OwnerOrderSignal>(ownerOrderSignalProvider(widget.menuId), (
      previous,
      next,
    ) {
      if (previous != null && previous.epoch == next.epoch) return;
      if (next.changedOrderId != widget.entryId) return;
      unawaited(_reload());
    });

    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final detail = _detail;
    final zoneLabel = detail == null
        ? null
        : deliveryGovernorateLabel(
            locale: widget.locale,
            governorateNameAr: detail.governorateNameAr,
            governorateNameEn: detail.governorateNameEn,
          );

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
                    child: Text(
                      widget.s.t('onlineOrdersDetailsTitle'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: widget.s.t('onlineOrdersClose'),
                  ),
                ],
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : detail == null
                    ? Center(child: Text(widget.s.t('onlineOrdersEmpty')))
                    : SingleChildScrollView(
                        controller: scrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OwnerOrderDetailBody(
                              detail: detail,
                              status: _status,
                              s: widget.s,
                              locale: widget.locale,
                              currencySuffix: _currencySuffix,
                              accent: const Color(0xFF059669),
                              showDeliveryFields: true,
                              zoneLabel: zoneLabel,
                            ),
                            if (_formatTimestamp(detail.updatedAt) != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _formatTimestamp(detail.updatedAt)!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSubtle,
                                ),
                              ),
                            ],
                          ],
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
