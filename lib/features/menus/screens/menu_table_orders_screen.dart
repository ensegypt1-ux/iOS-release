import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/activity_repository.dart';
import '../models/table_order_detail.dart';
import '../utils/table_order_utils.dart';

/// Table order history — log only (web `TableOrdersView`), no analytics.
class MenuTableOrdersScreen extends ConsumerStatefulWidget {
  const MenuTableOrdersScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuTableOrdersScreen> createState() =>
      _MenuTableOrdersScreenState();
}

class _MenuTableOrdersScreenState extends ConsumerState<MenuTableOrdersScreen> {
  static const _pageSize = 12;
  static const _accent = AppColors.accentPurple;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _entries = <MenuActivityEntry>[];
  var _page = 1;
  var _totalPages = 1;
  var _loading = true;
  var _loadingMore = false;
  String? _statusFilter;
  String? _error;
  Timer? _debounce;
  String _debouncedQuery = '';

  bool get _isProLocked => isProFeatureLocked(
        ref.read(authControllerProvider).user?.subscription,
        ProFeatureKey.orders,
      );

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
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final next = _searchController.text.trim();
      if (next == _debouncedQuery) return;
      setState(() => _debouncedQuery = next);
      _loadInitial();
    });
  }

  void _onScroll() {
    if (_loadingMore || _loading || _page >= _totalPages) return;
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 120) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    if (_isProLocked) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final page = await ref.read(activityRepositoryProvider).fetchActivityLogs(
            menuId: widget.menuId,
            page: 1,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'table',
          );
      if (!mounted) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(page.entries);
        _totalPages = page.totalPages;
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

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    setState(() => _loadingMore = true);
    final nextPage = _page + 1;
    try {
      final page = await ref.read(activityRepositoryProvider).fetchActivityLogs(
            menuId: widget.menuId,
            page: nextPage,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'table',
          );
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _entries.addAll(page.entries);
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openDetail(MenuActivityEntry entry) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _OrderDetailSheet(
        menuId: widget.menuId,
        entryId: entry.numericId,
        locale: locale,
        s: s,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_isProLocked) {
      return OwnerTabScaffold(
        menuId: widget.menuId,
        title: s.t('tableOrdersTab'),
        fallbackRoute: '/menus/${widget.menuId}/more',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long_outlined, size: 48),
                const SizedBox(height: 12),
                Text(s.t('proFeatureOrders'), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => navigateToProSubscription(
                    context,
                    menuId: widget.menuId,
                  ),
                  child: Text(s.t('proUpgradeTitle')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('tableOrdersTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _loadInitial,
      body: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: catalogContentPadding(context).copyWith(
                top: 8,
                bottom: 8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('tableOrdersHistorySubtitle'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: s.t('tableOrdersSearch'),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StatusChipFilter(
                          label: s.t('filterAll'),
                          selected: _statusFilter == null,
                          onTap: () => setState(() => _statusFilter = null),
                        ),
                        for (final status in const [
                          'pending',
                          'confirmed',
                          'prepared',
                          'delivered',
                          'cancelled',
                        ])
                          _StatusChipFilter(
                            label: orderStatusLabel(status, locale),
                            selected: _statusFilter == status,
                            onTap: () =>
                                setState(() => _statusFilter = status),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildListSliver(context, s, locale),
        ],
      ),
    );
  }

  Widget _buildListSliver(BuildContext context, AppStrings s, String locale) {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_error != null) {
      return SliverFillRemaining(
        child: Center(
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

    final visible = _entries.where((entry) {
      if (_statusFilter == null) return true;
      final status = resolveListEntryStatus(
        actionDetails: entry.actionDetails,
        orderStatus: entry.status,
      );
      return status == _statusFilter;
    }).toList();

    if (visible.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              _debouncedQuery.isNotEmpty
                  ? s.t('tableOrdersNoSearchResults')
                  : s.t('tableOrdersEmpty'),
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: catalogContentPadding(context),
      sliver: SliverList.separated(
        itemCount: visible.length + (_loadingMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index >= visible.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final entry = visible[index];
          final status = resolveListEntryStatus(
            actionDetails: entry.actionDetails,
            orderStatus: entry.status,
          );
          final colors = orderStatusColors(status);
          final time = entry.createdAt;
          final itemsPreview = entry.itemNames.take(2).join(' · ');

          return Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openDetail(entry),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _accent.withValues(alpha: 0.25)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: _accent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              size: 18,
                              color: _accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${s.t('orderIdLabel')} #${entry.orderId ?? entry.id}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (entry.tableNumber?.trim().isNotEmpty == true)
                                  Text(
                                    '${s.t('tableLabel')}: ${entry.tableNumber}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.bg,
                              borderRadius: BorderRadius.circular(20),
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
                      if (entry.customerName?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        Text('${s.t('customerLabel')}: ${entry.customerName}'),
                      ],
                      if (itemsPreview.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          itemsPreview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text('${s.t('itemsLabel')}: ${entry.itemsCount}'),
                          const Spacer(),
                          if (entry.totalPrice != null)
                            Text(
                              '${entry.totalPrice!.toStringAsFixed(0)}${s.t('currencyEgp')}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                        ],
                      ),
                      if (time.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          _formatTime(time, locale),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatTime(String raw, String locale) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat.yMMMd(locale).add_jm().format(dt.toLocal());
  }
}

class _OrderDetailSheet extends ConsumerStatefulWidget {
  const _OrderDetailSheet({
    required this.menuId,
    required this.entryId,
    required this.locale,
    required this.s,
  });

  final int menuId;
  final int entryId;
  final String locale;
  final AppStrings s;

  @override
  ConsumerState<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends ConsumerState<_OrderDetailSheet> {
  TableOrderDetail? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final detail = await ref.read(activityRepositoryProvider).fetchOrderDetail(
            menuId: widget.menuId,
            entryId: widget.entryId,
          );
      if (!mounted) return;
      setState(() {
        _detail = detail;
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
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Text(_error!)
              : _detail == null
                  ? Text(widget.s.t('tableOrdersEmpty'))
                  : _DetailBody(
                      detail: _detail!,
                      s: widget.s,
                      locale: widget.locale,
                    ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    required this.s,
    required this.locale,
  });

  final TableOrderDetail detail;
  final AppStrings s;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final status = resolveListEntryStatus(
      actionDetails: detail.actions
          .map((a) => {'status': a.status})
          .toList(),
      orderStatus: detail.orderStatus,
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${s.t('orderIdLabel')} #${detail.orderId}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          if (detail.tableNumber != null)
            Text('${s.t('tableLabel')}: ${detail.tableNumber}'),
          if (detail.customerName != null)
            Text('${s.t('customerLabel')}: ${detail.customerName}'),
          Text('${s.t('status')}: ${orderStatusLabel(status, locale)}'),
          if (detail.totalPrice != null)
            Text(
              '${s.t('totalLabel')}: ${detail.totalPrice!.toStringAsFixed(0)}${s.t('currencyEgp')}',
            ),
          const SizedBox(height: 12),
          Text(s.t('itemsLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
          ...detail.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${item.quantity ?? 1}× ${item.name ?? '—'} — ${(item.total ?? item.price ?? 0).toStringAsFixed(0)}${s.t('currencyEgp')}',
              ),
            ),
          ),
          if (detail.actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(s.t('orderTimeline'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            ...detail.actions.map((a) {
              final label = locale == 'ar' ? a.summaryAr : a.summaryEn;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  label?.isNotEmpty == true ? label! : (a.action ?? ''),
                ),
                subtitle: a.time != null ? Text(a.time!) : null,
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _StatusChipFilter extends StatelessWidget {
  const _StatusChipFilter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}
