import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/menus/data/activity_log_display.dart';
import '../../../features/menus/data/activity_repository.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../data/menu_activity_recorder_provider.dart';
import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/home_dashboard_widgets.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';

class MenuActivityLogScreen extends ConsumerStatefulWidget {
  const MenuActivityLogScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuActivityLogScreen> createState() =>
      _MenuActivityLogScreenState();
}

class _MenuActivityLogScreenState extends ConsumerState<MenuActivityLogScreen> {
  static const _pageSize = 20;

  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  final _entries = <MenuActivityEntry>[];
  var _page = 1;
  var _totalPages = 1;
  var _loading = true;
  var _loadingMore = false;
  String? _error;
  Timer? _debounce;
  String _debouncedQuery = '';

  bool get _isFreePlan =>
      isFreePlanUser(ref.read(authControllerProvider).user?.subscription);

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
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 120) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _entries.clear();
    });
    try {
      final locale = ref.read(localeProvider);
      final page = await ref
          .read(activityRepositoryProvider)
          .fetchAggregatedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: 1,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            includeProSources: !_isFreePlan,
          );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page.entries);
        _page = page.page;
        _totalPages = page.totalPages;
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

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _totalPages) return;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _page + 1;
      final locale = ref.read(localeProvider);
      final page = await ref
          .read(activityRepositoryProvider)
          .fetchAggregatedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: nextPage,
            limit: _pageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            includeProSources: !_isFreePlan,
          );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page.entries);
        _page = page.page;
        _totalPages = page.totalPages;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(activityLogRefreshProvider, (previous, next) {
      if (previous != next) _loadInitial();
    });
    ref.listen<Map<int, int>>(menuCatalogRefreshProvider, (previous, next) {
      final version = next[widget.menuId] ?? 0;
      final prevVersion = previous?[widget.menuId] ?? 0;
      if (version != prevVersion) _loadInitial();
    });

    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final headerPadding = shellTabContentPadding(context);

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: NestedScreenAppBar(
          backgroundColor: AppColors.pageBackground,
          title: Text(
            s.t('activityLogTab'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          fallbackRoute: '/menus/${widget.menuId}/more',
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: SubSpacing.xs),
              child: LocaleToggle(compact: true),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: headerPadding.copyWith(bottom: SubSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t('activityLogSubtitle'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                  ),
                  const SizedBox(height: SubSpacing.xs),
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: s.t('activitySearchHint'),
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildContent(context, s, headerPadding)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppStrings s,
    EdgeInsets listPadding,
  ) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (_error != null) {
      return _ErrorBody(
        title: s.t('activityLoadFailed'),
        onRetry: _loadInitial,
        retryLabel: s.t('retry'),
      );
    }

    if (_entries.isEmpty) {
      return _EmptyBody(
        label: _debouncedQuery.isEmpty
            ? s.t('noRecentActivity')
            : s.t('activityNoResults'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: listPadding.copyWith(top: 0),
        itemCount: _entries.length + (_loadingMore ? 1 : 0),
        separatorBuilder: (context, _) => const SizedBox(height: SubSpacing.xs),
        itemBuilder: (context, index) {
          if (index >= _entries.length) {
            return const Padding(
              padding: EdgeInsets.all(SubSpacing.sm),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          return _ActivityEntryCard(
            entry: _entries[index],
            locale: ref.read(localeProvider),
            s: s,
          );
        },
      ),
    );
  }
}

class _ActivityEntryCard extends StatelessWidget {
  const _ActivityEntryCard({
    required this.entry,
    required this.locale,
    required this.s,
  });

  final MenuActivityEntry entry;
  final String locale;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final category = resolveAuditCategory(entry);
    final entityLabel = auditCategoryLabel(s, category);
    final actionKind = resolveActivityActionKind(entry);
    final (entityBgHex, entityFgHex) = auditCategoryColors(category);
    final entityBadgeBg = _hexColor(entityBgHex).withValues(alpha: 0.12);
    final entityBadgeFg = _hexColor(entityFgHex);

    final actionLabel = actionKind != null
        ? activityActionKindLabel(s, actionKind)
        : null;
    final actionColors = actionKind != null
        ? activityActionKindColors(actionKind)
        : null;

    final icon = _iconForEntry(entry);
    final iconColor = _iconColorForEntry(category);

    return Container(
      padding: const EdgeInsets.all(SubSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (actionLabel != null && actionColors != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _hexColor(actionColors.$1)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            actionLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _hexColor(actionColors.$2),
                            ),
                          ),
                        ),
                      ),
                    Text(
                      entry.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (entry.entityName != null &&
                        entry.entityName!.trim().isNotEmpty &&
                        !entry.title.contains(entry.entityName!.trim()))
                      Text(
                        entry.entityName!.trim(),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    if (entry.orderId != null && entry.orderId!.isNotEmpty)
                      Text(
                        '${s.t('activityOrderId')}: #${entry.orderId}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSubtle,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: entityBadgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  entityLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: entityBadgeFg,
                  ),
                ),
              ),
            ],
          ),
          if (entry.entityType == 'order' && entry.actionType.isNotEmpty) ...[
            const SizedBox(height: SubSpacing.xs),
            _MetaChip(
              label: activityActionBadgeLabel(entry, locale),
            ),
          ],
          const SizedBox(height: SubSpacing.xs),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (entry.userName != null && entry.userName!.trim().isNotEmpty)
                _MetaRow(
                  icon: Icons.person_outline_rounded,
                  text: entry.userName!.trim(),
                ),
              if (entry.itemCount > 0)
                _MetaRow(
                  icon: Icons.restaurant_menu_outlined,
                  text: '${entry.itemCount} ${s.t('importReviewItems')}',
                ),
              if (entry.totalPrice != null)
                _MetaRow(
                  icon: Icons.payments_outlined,
                  text: entry.totalPrice!.toStringAsFixed(1),
                ),
              if (entry.createdAt.isNotEmpty)
                _MetaRow(
                  icon: Icons.schedule_rounded,
                  text: formatDashboardRelativeTime(entry.createdAt, locale),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color _hexColor(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    final value = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
    return Color(int.parse(value, radix: 16));
  }

  IconData _iconForEntry(MenuActivityEntry entry) {
    final type = entry.entityType.trim().toLowerCase();
    return switch (type) {
      'order' => Icons.receipt_long_rounded,
      'item' => Icons.restaurant_rounded,
      'category' => Icons.folder_open_rounded,
      'staff' => Icons.people_outline_rounded,
      'table' => Icons.table_bar_rounded,
      'ad' => Icons.campaign_outlined,
      'settings' => Icons.settings_rounded,
      _ => Icons.history_rounded,
    };
  }

  Color _iconColorForEntry(AuditActionCategory category) {
    final (bgHex, fgHex) = auditCategoryColors(category);
    return _hexColor(fgHex);
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textSubtle),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _EmptyBody extends StatelessWidget {
  const _EmptyBody({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SubSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.history_rounded,
              size: 44,
              color: AppColors.textSubtle,
            ),
            const SizedBox(height: SubSpacing.sm),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.title,
    required this.onRetry,
    required this.retryLabel,
  });

  final String title;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SubSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 44,
              color: AppColors.error,
            ),
            const SizedBox(height: SubSpacing.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: SubSpacing.sm),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
