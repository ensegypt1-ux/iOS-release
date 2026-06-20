import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/activity_repository.dart';
import '../models/table_order_detail.dart';
import '../utils/table_order_utils.dart';

/// Delivery / online orders — read-only log with status display.
class MenuOnlineOrdersScreen extends ConsumerStatefulWidget {
  const MenuOnlineOrdersScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuOnlineOrdersScreen> createState() =>
      _MenuOnlineOrdersScreenState();
}

class _MenuOnlineOrdersScreenState extends ConsumerState<MenuOnlineOrdersScreen> {
  static const _pageSize = 12;
  static const _accent = Color(0xFF059669);

  final _searchController = TextEditingController();
  final _entries = <MenuActivityEntry>[];
  var _page = 1;
  var _totalPages = 1;
  var _loading = true;
  String? _error;
  String? _menuCurrency;
  Timer? _debounce;
  String _debouncedQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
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
    await _fetchPage(1);
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      final next = _searchController.text.trim();
      if (next == _debouncedQuery) return;
      setState(() => _debouncedQuery = next);
      _fetchPage(1);
    });
  }

  Future<void> _fetchPage(int page, {bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await ref.read(activityRepositoryProvider).fetchActivityLogs(
            menuId: widget.menuId,
            page: page,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            channel: 'delivery',
          );
      if (!mounted) return;
      setState(() {
        _page = page;
        _entries
          ..clear()
          ..addAll(result.entries);
        _totalPages = result.totalPages;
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

  String _formatCurrency(num? value) {
    if (value == null) return '—';
    final amount = value.toStringAsFixed(0);
    final currency = _menuCurrency?.trim();
    if (currency != null && currency.isNotEmpty) {
      return '$amount $currency';
    }
    return '$amount${AppStrings(ref.read(localeProvider)).t('currencyEgp')}';
  }

  String _formatTime(String raw, String locale) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return DateFormat.yMMMd(locale).add_jm().format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final pendingCount = countPendingOrders(_entries);
    final isFiltered = _debouncedQuery.isNotEmpty;

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('onlineOrdersTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: () => _fetchPage(_page),
      body: CustomScrollView(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          s.t('onlineOrdersHistorySubtitle'),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      ),
                      if (pendingCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFFCD34D)),
                          ),
                          child: Text(
                            s
                                .t('onlineOrdersPendingBadge')
                                .replaceAll('{count}', '$pendingCount'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: s.t('onlineOrdersSearch'),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _fetchPage(_page),
                      child: Text(s.t('retry')),
                    ),
                  ],
                ),
              ),
            )
          else if (_entries.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delivery_dining_outlined,
                        size: 40,
                        color: _accent.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isFiltered
                            ? s.t('onlineOrdersNoSearchResults')
                            : s.t('onlineOrdersEmpty'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      if (!isFiltered) ...[
                        const SizedBox(height: 8),
                        Text(
                          s.t('onlineOrdersEmptyDescription'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: catalogContentPadding(context),
              sliver: SliverList.separated(
                itemCount: _entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final entry = _entries[index];
                  return _DeliveryOrderCard(
                    entry: entry,
                    s: s,
                    locale: locale,
                    currencyLabel: _menuCurrency ?? '',
                    formatCurrency: _formatCurrency,
                    formatTime: _formatTime,
                    onView: () => _openDetail(entry),
                  );
                },
              ),
            ),
            if (_totalPages > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: catalogContentPadding(context).copyWith(
                    top: 8,
                    bottom: 16,
                  ),
                  child: _OrdersPaginationBar(
                    page: _page,
                    totalPages: _totalPages,
                    s: s,
                    onPageChange: _fetchPage,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DeliveryOrderCard extends StatelessWidget {
  const _DeliveryOrderCard({
    required this.entry,
    required this.s,
    required this.locale,
    required this.currencyLabel,
    required this.formatCurrency,
    required this.formatTime,
    required this.onView,
  });

  final MenuActivityEntry entry;
  final AppStrings s;
  final String locale;
  final String currencyLabel;
  final String Function(num?) formatCurrency;
  final String Function(String, String) formatTime;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final status = resolveListEntryStatus(
      actionDetails: entry.actionDetails,
      orderStatus: entry.status,
    );
    final colors = orderStatusColors(status);
    final time = resolveEntryTime(entry.actionDetails) ?? entry.createdAt;
    final zoneLabel = deliveryGovernorateLabel(
      locale: locale,
      governorateNameAr: entry.governorateNameAr,
      governorateNameEn: entry.governorateNameEn,
    );

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.1),
                    _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.03),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.delivery_dining_outlined,
                      color: _MenuOnlineOrdersScreenState._accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.t('onlineOrdersColOrderId')} #${entry.orderId ?? entry.id}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (zoneLabel != null)
                          Text(
                            '${s.t('onlineOrdersColZone')}: $zoneLabel',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.customerName?.trim().isNotEmpty == true)
                    _CardField(
                      label: s.t('onlineOrdersColCustomer'),
                      value: entry.customerName!.trim(),
                    ),
                  if (entry.customerPhone?.trim().isNotEmpty == true)
                    _CardField(
                      label: s.t('onlineOrdersColPhone'),
                      value: entry.customerPhone!.trim(),
                    ),
                  if (entry.customerAddress?.trim().isNotEmpty == true)
                    _CardField(
                      label: s.t('onlineOrdersColAddress'),
                      value: entry.customerAddress!.trim(),
                      maxLines: 2,
                    ),
                  _CardField(
                    label: s.t('itemsLabel'),
                    value: '${entry.itemsCount}',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatCurrency(entry.totalPrice),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      if (time.isNotEmpty)
                        Text(
                          formatTime(time, locale),
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: OutlinedButton.icon(
                onPressed: onView,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: Text(s.t('onlineOrdersView')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _MenuOnlineOrdersScreenState._accent,
                  side: BorderSide(
                    color: _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.35),
                  ),
                  minimumSize: const Size.fromHeight(40),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardField extends StatelessWidget {
  const _CardField({
    required this.label,
    required this.value,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersPaginationBar extends StatelessWidget {
  const _OrdersPaginationBar({
    required this.page,
    required this.totalPages,
    required this.s,
    required this.onPageChange,
  });

  final int page;
  final int totalPages;
  final AppStrings s;
  final ValueChanged<int> onPageChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s
                  .t('paginationPageLabel')
                  .replaceAll('{page}', '$page')
                  .replaceAll('{total}', '$totalPages'),
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          IconButton(
            onPressed: page > 1 ? () => onPageChange(page - 1) : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: s.t('paginationPrevious'),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _MenuOnlineOrdersScreenState._accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$page',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: page < totalPages ? () => onPageChange(page + 1) : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: s.t('paginationNext'),
          ),
        ],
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

  String _formatCurrency(num? value) {
    if (value == null) return '—';
    final amount = value.toStringAsFixed(0);
    final currency = widget.currency.trim();
    if (currency.isNotEmpty) return '$amount $currency';
    return '$amount${widget.s.t('currencyEgp')}';
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final detail = _detail;
    final status = resolveListEntryStatus(
      actionDetails: widget.entry.actionDetails,
      orderStatus: detail?.orderStatus ?? widget.entry.status,
    );

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.45,
      maxChildSize: 0.95,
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
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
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
                                child: _DetailBody(
                                  detail: detail,
                                  entry: widget.entry,
                                  status: status,
                                  s: widget.s,
                                  locale: widget.locale,
                                  formatCurrency: _formatCurrency,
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

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    required this.entry,
    required this.status,
    required this.s,
    required this.locale,
    required this.formatCurrency,
  });

  final TableOrderDetail detail;
  final MenuActivityEntry entry;
  final String status;
  final AppStrings s;
  final String locale;
  final String Function(num?) formatCurrency;

  @override
  Widget build(BuildContext context) {
    final zoneLabel = deliveryGovernorateLabel(
      locale: locale,
      governorateNameAr: detail.governorateNameAr ?? entry.governorateNameAr,
      governorateNameEn: detail.governorateNameEn ?? entry.governorateNameEn,
    );
    final when = resolveEntryTime(entry.actionDetails) ?? entry.createdAt;
    final whenLabel = when.isNotEmpty
        ? DateFormat.yMMMd(locale).add_jm().format(
              DateTime.tryParse(when)?.toLocal() ?? DateTime.now(),
            )
        : s.t('onlineOrdersNotProvided');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${s.t('onlineOrdersColOrderId')} #${detail.orderId}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Text(
          s.t('onlineOrdersDeliveryDetailsTitle'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _DetailRow(
          label: s.t('onlineOrdersColCustomer'),
          value: detail.customerName ?? entry.customerName,
        ),
        _DetailRow(
          label: s.t('onlineOrdersColPhone'),
          value: detail.customerPhone ?? entry.customerPhone,
        ),
        _DetailRow(label: s.t('onlineOrdersDetailsZone'), value: zoneLabel),
        _DetailRow(label: s.t('onlineOrdersDetailsWhen'), value: whenLabel),
        _DetailRow(
          label: s.t('onlineOrdersColAddress'),
          value: detail.customerAddress ?? entry.customerAddress,
          multiline: true,
        ),
        _DetailRow(
          label: s.t('onlineOrdersColNotes'),
          value: detail.deliveryNotes ?? entry.orderNotes,
          multiline: true,
          emptyLabel: s.t('onlineOrdersNoNotes'),
        ),
        if (detail.deliveryFee != null && detail.deliveryFee! > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('onlineOrdersDetailsDeliveryFee'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  formatCurrency(detail.deliveryFee),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text('${s.t('status')}: ${orderStatusLabel(status, locale)}'),
        Text('${s.t('totalLabel')}: ${formatCurrency(detail.totalPrice)}'),
        const SizedBox(height: 12),
        Text(s.t('itemsLabel'), style: const TextStyle(fontWeight: FontWeight.w600)),
        if (detail.items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(s.t('onlineOrdersNotProvided')),
          )
        else
          ...detail.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${item.quantity ?? 1}× ${item.name ?? '—'} — ${formatCurrency(item.total ?? item.price ?? 0)}',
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
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.multiline = false,
    this.emptyLabel,
  });

  final String label;
  final String? value;
  final bool multiline;
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    final trimmed = value?.trim();
    final hasValue = trimmed != null && trimmed.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            hasValue ? trimmed : (emptyLabel ?? '—'),
            maxLines: multiline ? null : 1,
            overflow: multiline ? null : TextOverflow.ellipsis,
            style: TextStyle(
              color: hasValue ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
