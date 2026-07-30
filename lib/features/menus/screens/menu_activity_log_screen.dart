import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/realtime/owner_realtime_providers.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/menus/data/activity_log_display.dart';
import '../../../features/menus/data/activity_repository.dart';
import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_activity_recorder_provider.dart';
import '../utils/scalable_activity_list.dart';

/// Owner activity log — audit trail matching the web dashboard Activity Log.
class MenuActivityLogScreen extends ConsumerStatefulWidget {
  const MenuActivityLogScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuActivityLogScreen> createState() =>
      _MenuActivityLogScreenState();
}

class _MenuActivityLogScreenState extends ConsumerState<MenuActivityLogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _entries = <MenuActivityEntry>[];
  final _seenIds = <String>{};

  var _page = 1;
  var _totalPages = 1;
  var _loading = true;
  var _loadingMore = false;
  var _loadMoreError = false;
  var _realtimeRefreshing = false;
  String? _error;
  Timer? _debounce;
  String _debouncedQuery = '';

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

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _loadMoreError = false;
      _page = 1;
      _totalPages = 1;
      _entries.clear();
      _seenIds.clear();
    });

    try {
      final locale = ref.read(localeProvider);
      final page = await ref
          .read(activityRepositoryProvider)
          .fetchPagedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: 1,
            limit: kOwnerActivityPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            includeLocal: true,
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

  /// Silent refetch of the newest page after a live activity event.
  Future<void> _refreshFromRealtime() async {
    if (_loading || _realtimeRefreshing) return;
    _realtimeRefreshing = true;

    try {
      final locale = ref.read(localeProvider);
      final page = await ref
          .read(activityRepositoryProvider)
          .fetchPagedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: 1,
            limit: kOwnerActivityPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            includeLocal: true,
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
      });
    } catch (_) {
      // Keep the currently loaded audit trail.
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
    try {
      final locale = ref.read(localeProvider);
      final page = await ref
          .read(activityRepositoryProvider)
          .fetchPagedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: nextPage,
            limit: kOwnerActivityPageSize,
            query: _debouncedQuery.isEmpty ? null : _debouncedQuery,
            includeLocal: false,
          );
      if (!mounted) return;
      final added = appendUniqueActivityEntries(
        seenIds: _seenIds,
        incoming: page.entries,
      );
      setState(() {
        _page = nextPage;
        _totalPages = page.totalPages < 1 ? 1 : page.totalPages;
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

  List<MenuActivityEntry> get _sortedEntries {
    final list = List<MenuActivityEntry>.from(_entries);
    sortNewestActivityFirst(list);
    return list;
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

    // Keeps this menu subscribed to live order activity while the screen lives.
    ref.watch(ownerRealtimeMenuProvider(widget.menuId));
    ref.listen<OwnerOrderSignal>(ownerOrderSignalProvider(widget.menuId), (
      previous,
      next,
    ) {
      if (previous != null && previous.epoch == next.epoch) return;
      unawaited(_refreshFromRealtime());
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
              padding: headerPadding.copyWith(bottom: SubSpacing.sm),
              child: _AuditHeader(
                subtitle: s.t('activityLogSubtitle'),
                searchHint: s.t('activitySearchHint'),
                controller: _searchController,
              ),
            ),
            Expanded(child: _buildContent(context, s, locale, headerPadding)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppStrings s,
    String locale,
    EdgeInsets listPadding,
  ) {
    if (_loading) {
      return ListView(
        padding: listPadding.copyWith(top: 0),
        children: const [
          _AuditSkeletonCard(),
          SizedBox(height: 12),
          _AuditSkeletonCard(),
          SizedBox(height: 12),
          _AuditSkeletonCard(),
          SizedBox(height: 12),
          _AuditSkeletonCard(),
        ],
      );
    }

    if (_error != null) {
      return _ErrorBody(
        title: s.t('activityLoadFailed'),
        onRetry: _loadInitial,
        retryLabel: s.t('retry'),
      );
    }

    final sorted = _sortedEntries;
    if (sorted.isEmpty) {
      return _EmptyBody(
        label: _debouncedQuery.isEmpty
            ? s.t('noRecentActivity')
            : s.t('activityNoResults'),
        hint: _debouncedQuery.isEmpty ? s.t('activityHint') : null,
      );
    }

    final footerCount = (_loadingMore || _loadMoreError) ? 1 : 0;

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: listPadding.copyWith(top: 0, bottom: 24),
        itemCount: sorted.length + footerCount,
        separatorBuilder: (context, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index >= sorted.length) {
            return OwnerListFooter(
              loadingMore: _loadingMore,
              loadMoreError: _loadMoreError,
              errorLabel: s.t('activityLoadMoreError'),
              retryLabel: s.t('retry'),
              onRetry: _loadMore,
            );
          }
          return _AuditActivityRow(
            entry: sorted[index],
            locale: locale,
            s: s,
            onOpen: () => _openDetail(context, sorted[index], s, locale),
          );
        },
      ),
    );
  }

  Future<void> _openDetail(
    BuildContext context,
    MenuActivityEntry entry,
    AppStrings s,
    String locale,
  ) async {
    final category = resolveAuditCategory(entry);
    final (badgeBg, badgeFg) = auditCategoryBadgeColors(category);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                resolveAuditTitle(entry),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      auditCategoryLabel(s, category),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  if (entry.userName?.trim().isNotEmpty == true)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          entry.userName!.trim(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (!entry.isUndated && entry.createdAt.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  formatAuditActivityTime(entry.createdAt, locale),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AuditHeader extends StatelessWidget {
  const _AuditHeader({
    required this.subtitle,
    required this.searchHint,
    required this.controller,
  });

  final String subtitle;
  final String searchHint;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF8FAFC),
            Color(0xFFFFFFFF),
            Color(0xFFF5F3FF),
          ],
        ),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF334155), Color(0xFF0F172A)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF475569),
                        height: 1.4,
                        fontSize: 13,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: searchHint,
              hintStyle: TextStyle(
                color: AppColors.textSubtle,
                fontSize: 13,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textSubtle,
              ),
              isDense: true,
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColors.accentPurple.withValues(alpha: 0.55),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Row card matching web `RecentActivityList` / audit timeline entry chrome.
class _AuditActivityRow extends StatelessWidget {
  const _AuditActivityRow({
    required this.entry,
    required this.locale,
    required this.s,
    required this.onOpen,
  });

  final MenuActivityEntry entry;
  final String locale;
  final AppStrings s;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final category = resolveAuditCategory(entry);
    final (badgeBg, badgeFg) = auditCategoryBadgeColors(category);
    final title = resolveAuditTitle(entry);
    final timeLabel = entry.isUndated || entry.createdAt.isEmpty
        ? ''
        : formatAuditActivityTime(entry.createdAt, locale);
    final actor = entry.userName?.trim();

    return Material(
      color: const Color(0xFFF8FAFC).withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Icon(
                  auditCategoryIcon(category),
                  size: 16,
                  color: AppColors.accentPurple,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            auditCategoryLabel(s, category),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: badgeFg,
                            ),
                          ),
                        ),
                        if (actor != null && actor.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_outline_rounded,
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                actor,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (timeLabel.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 148),
                    child: Text(
                      timeLabel,
                      textAlign: TextAlign.end,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AuditSkeletonCard extends StatelessWidget {
  const _AuditSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _EmptyBody extends StatelessWidget {
  const _EmptyBody({required this.label, this.hint});

  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SubSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.schedule_rounded,
                size: 28,
                color: AppColors.textSubtle,
              ),
            ),
            const SizedBox(height: SubSpacing.sm),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hint != null && hint!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSubtle,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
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
