import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_analytics.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_analytics_repository.dart';
import '../widgets/menu_pro_analytics_panel.dart';

class MenuAnalyticsScreen extends ConsumerStatefulWidget {
  const MenuAnalyticsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuAnalyticsScreen> createState() =>
      _MenuAnalyticsScreenState();
}

class _MenuAnalyticsScreenState extends ConsumerState<MenuAnalyticsScreen> {
  MenuDetailResponse? _detail;
  MenuAnalyticsResponse? _analytics;
  List<MenuAnalyticsRankedItem> _topOrdered = const [];
  var _period = '7d';
  var _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool get _isFreePlan =>
      isFreePlanUser(ref.read(authControllerProvider).user?.subscription);

  String get _effectivePeriod => _isFreePlan ? '7d' : _period;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      final analytics =
          await ref.read(menuAnalyticsRepositoryProvider).fetchAnalytics(
                menuId: widget.menuId,
                period: _effectivePeriod,
                currency: detail.menu.currency,
              );

      List<MenuAnalyticsRankedItem> topOrdered = const [];
      if (!_isFreePlan) {
        if (analytics.topOrderedItems.isNotEmpty) {
          topOrdered = analytics.topOrderedItems
              .map(
                (item) => MenuAnalyticsRankedItem(
                  id: item['menuItemId'] ?? item['id'] ?? '',
                  label: item['name']?.toString() ?? '—',
                  count: (item['count'] as num?)?.toInt() ?? 0,
                ),
              )
              .toList();
        } else if (!analytics.isDemoData) {
          topOrdered = await ref
              .read(menuAnalyticsRepositoryProvider)
              .fetchTopOrderedFromActivity(menuId: widget.menuId);
        }
      }

      if (!mounted) return;
      setState(() {
        _detail = detail;
        _analytics = analytics;
        _topOrdered = topOrdered;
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

  int get _activeItemsRate {
    final detail = _detail;
    if (detail == null || detail.itemsCount <= 0) return 0;
    return ((detail.activeItemsCount / detail.itemsCount) * 100).round();
  }

  int get _displayTotalViews =>
      _analytics?.summary.totalViews ?? _detail?.views ?? 0;

  Future<void> _exportCsv() async {
    final data = _analytics;
    if (data == null) return;
    final s = data.summary;
    final rows = [
      ['Metric', 'Value'],
      ['Total Views', '${s.totalViews}'],
      ['Views Today', '${s.viewsToday}'],
      ['Views This Week', '${s.viewsThisWeek}'],
      ['Total Orders', '${s.totalOrders ?? 0}'],
      ['Conversion Rate', '${s.conversionRate ?? 0}%'],
      ['Average Order Value', '${s.averageOrderValue ?? 0}'],
      ['Revenue Today', '${s.revenueToday ?? 0}'],
      ['Revenue This Week', '${s.revenueThisWeek ?? 0}'],
      ['Period', data.period],
    ];
    final csv = rows.map((r) => r.map((c) => '"$c"').join(',')).join('\n');
    await SharePlus.instance.share(
      ShareParams(
        text: csv,
        subject: 'menu-analytics-${widget.menuId}-${data.period}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final minBodyHeight = MediaQuery.sizeOf(context).height * 0.55;

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: NestedScreenAppBar(
          backgroundColor: AppColors.background,
          title: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width - 112,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.t('analyticsPageTitle'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                  ),
                  Text(
                    _isFreePlan
                        ? s.t('analyticsPageFreeSubtitle')
                        : s.t('analyticsPageSubtitle'),
                    softWrap: true,
                    maxLines: 2,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                  ),
                ],
              ),
            ),
          ),
          fallbackRoute: '/menus/${widget.menuId}/more',
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
              child: LocaleToggle(compact: true),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: shellTabContentPadding(context),
                sliver: SliverToBoxAdapter(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minBodyHeight),
                    child: _error != null
                        ? _ErrorBody(
                            message: _error!,
                            onRetry: _load,
                            retryLabel: s.t('retry'),
                            title: s.t('analyticsLoadFailed'),
                          )
                        : MenuProAnalyticsPanel(
                            analytics: _analytics,
                            loading: _loading,
                            isFreePlan: _isFreePlan,
                            locale: locale,
                            menuId: widget.menuId,
                            menuCurrency: _detail?.menu.currency,
                            period: _effectivePeriod,
                            onPeriodChange: _isFreePlan
                                ? null
                                : (next) {
                                    setState(() => _period = next);
                                    _load();
                                  },
                            displayTotalViews: _displayTotalViews,
                            activeItemsRate: _activeItemsRate,
                            tablesCount: 0,
                            totalOrders:
                                _analytics?.summary.totalOrders ?? 0,
                            topOrderedDisplay: _topOrdered,
                            onExport: _isFreePlan ? null : _exportCsv,
                            emptyMessage: s.t('noVisitData'),
                          ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.onRetry,
    required this.retryLabel,
    required this.title,
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bar_chart_outlined,
              size: 40,
              color: AppColors.textSubtle,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
