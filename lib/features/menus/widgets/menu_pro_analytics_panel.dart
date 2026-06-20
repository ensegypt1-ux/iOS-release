import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu_analytics.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_analytics_utils.dart';
import 'menu_analytics_widgets.dart';

class MenuProAnalyticsPanel extends StatelessWidget {
  const MenuProAnalyticsPanel({
    super.key,
    required this.analytics,
    required this.loading,
    required this.isFreePlan,
    required this.locale,
    required this.menuId,
    this.menuCurrency,
    required this.period,
    required this.onPeriodChange,
    required this.displayTotalViews,
    required this.activeItemsRate,
    required this.tablesCount,
    required this.totalOrders,
    required this.topOrderedDisplay,
    this.onExport,
    this.emptyMessage,
  });

  final MenuAnalyticsResponse? analytics;
  final bool loading;
  final bool isFreePlan;
  final String locale;
  final int menuId;
  final String? menuCurrency;
  final String period;
  final ValueChanged<String>? onPeriodChange;
  final int displayTotalViews;
  final int activeItemsRate;
  final int tablesCount;
  final int totalOrders;
  final List<MenuAnalyticsRankedItem> topOrderedDisplay;
  final VoidCallback? onExport;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          AnalyticsInsightsSkeleton(),
          SizedBox(height: 12),
          AnalyticsInsightsSkeleton(),
        ],
      );
    }

    if (analytics == null) {
      return _AnalyticsEmptyState(message: emptyMessage ?? '—');
    }

    if (isFreePlan) {
      return _FreePlanContent(
        analytics: analytics!,
        locale: locale,
        displayTotalViews: displayTotalViews,
        activeItemsRate: activeItemsRate,
      );
    }

    return _ProPlanContent(
      analytics: analytics,
      locale: locale,
      menuId: menuId,
      menuCurrency: menuCurrency,
      period: period,
      onPeriodChange: onPeriodChange,
      displayTotalViews: displayTotalViews,
      activeItemsRate: activeItemsRate,
      tablesCount: tablesCount,
      totalOrders: totalOrders,
      topOrderedDisplay: topOrderedDisplay,
      onExport: onExport,
    );
  }
}

class _FreePlanContent extends StatelessWidget {
  const _FreePlanContent({
    required this.analytics,
    required this.locale,
    required this.displayTotalViews,
    required this.activeItemsRate,
  });

  final MenuAnalyticsResponse analytics;
  final String locale;
  final int displayTotalViews;
  final int activeItemsRate;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);
    final topVisited = analytics.topVisitedItems
        .map(
          (item) => MenuAnalyticsRankedItem(
            id: item.id,
            label: getAnalyticsItemName(
              {
                'name': item.name,
                'nameAr': item.nameAr,
                'nameEn': item.nameEn,
              },
              locale,
            ),
            count: item.views,
          ),
        )
        .toList();

    final metrics = _freeBasicMetrics(
      s: s,
      analytics: analytics,
      displayTotalViews: displayTotalViews,
      activeItemsRate: activeItemsRate,
      locale: locale,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (analytics.isDemoData) ...[
          AnalyticsDemoDataBanner(message: s.t('demoDataBanner')),
          const SizedBox(height: 12),
        ],
        AnalyticsFreePlanBanner(message: s.t('freePlanLimit7d')),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('insightsTitle'),
          icon: Icons.insights_rounded,
          child: AnalyticsMetricsGrid(items: metrics, columns: 2),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('topVisitedItems'),
          hint: s.t('topVisitedItemsHint'),
          icon: Icons.visibility_outlined,
          child: AnalyticsRankedList(
            items: topVisited,
            emptyMessage: s.t('noVisitData'),
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('viewsChartTitle7d'),
          icon: Icons.show_chart_rounded,
          child: AnalyticsBarChart(
            points: analytics.viewsOverTime,
            locale: locale,
            emptyMessage: s.t('noVisitData'),
          ),
        ),
      ],
    );
  }
}

class _AnalyticsEmptyState extends StatelessWidget {
  const _AnalyticsEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.insights_outlined,
              size: 40,
              color: AppColors.textSubtle,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProPlanContent extends StatelessWidget {
  const _ProPlanContent({
    required this.analytics,
    required this.locale,
    required this.menuId,
    this.menuCurrency,
    required this.period,
    required this.onPeriodChange,
    required this.displayTotalViews,
    required this.activeItemsRate,
    required this.tablesCount,
    required this.totalOrders,
    required this.topOrderedDisplay,
    this.onExport,
  });

  final MenuAnalyticsResponse? analytics;
  final String locale;
  final int menuId;
  final String? menuCurrency;
  final String period;
  final ValueChanged<String>? onPeriodChange;
  final int displayTotalViews;
  final int activeItemsRate;
  final int tablesCount;
  final int totalOrders;
  final List<MenuAnalyticsRankedItem> topOrderedDisplay;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);
    final data = analytics;
    if (data == null) {
      return _AnalyticsEmptyState(
        message: AppStrings(locale).t('noVisitData'),
      );
    }

    final currency = resolveMenuCurrency(
      summaryCurrency: data.summary.currency,
      menuCurrency: menuCurrency,
    );
    final topVisited = data.topVisitedItems
        .map(
          (item) => MenuAnalyticsRankedItem(
            id: item.id,
            label: getAnalyticsItemName(
              {
                'name': item.name,
                'nameAr': item.nameAr,
                'nameEn': item.nameEn,
              },
              locale,
            ),
            count: item.views,
          ),
        )
        .toList();

    final summaryMetrics = _summaryMetrics(
      s: s,
      analytics: data,
      displayTotalViews: displayTotalViews,
      activeItemsRate: activeItemsRate,
      tablesCount: tablesCount,
      totalOrders: totalOrders,
      locale: locale,
      currency: currency,
    );

    final viewsChartTitle = switch (period) {
      '30d' => s.t('viewsChartTitle30d'),
      '90d' => s.t('viewsChartTitle90d'),
      _ => s.t('viewsChartTitle7d'),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.isDemoData) ...[
          AnalyticsDemoDataBanner(message: s.t('demoDataBanner')),
          const SizedBox(height: 12),
        ],
        if (onPeriodChange != null) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AnalyticsPeriodTabs(
                period: period,
                labels: {
                  '7d': s.t('period7d'),
                  '30d': s.t('period30d'),
                  '90d': s.t('period90d'),
                },
                onChanged: onPeriodChange!,
              ),
              if (onExport != null)
                OutlinedButton.icon(
                  onPressed: onExport,
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(s.t('exportCsv')),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (data.comparison != null) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AnalyticsChangeBadge(
                value: data.comparison!.viewsChangePercent,
                label: s.t('vsPreviousPeriod'),
              ),
              AnalyticsChangeBadge(
                value: data.comparison!.ordersChangePercent,
                label: s.t('ordersVsPrevious'),
              ),
              AnalyticsChangeBadge(
                value: data.comparison!.revenueChangePercent,
                label: s.t('revenueVsPrevious'),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        AnalyticsSectionCard(
          title: s.t('insightsTitle'),
          icon: Icons.insights_rounded,
          child: AnalyticsMetricsGrid(items: summaryMetrics, columns: 2),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('topVisitedItems'),
          hint: s.t('topVisitedItemsHint'),
          icon: Icons.visibility_outlined,
          child: AnalyticsRankedList(
            items: topVisited,
            emptyMessage: s.t('noVisitData'),
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('topOrderedItems'),
          hint: s.t('topOrderedItemsHint'),
          icon: Icons.receipt_long_outlined,
          child: AnalyticsRankedList(
            items: topOrderedDisplay,
            emptyMessage: s.t('noOrderData'),
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: viewsChartTitle,
          icon: Icons.show_chart_rounded,
          child: AnalyticsBarChart(
            points: data.viewsOverTime,
            locale: locale,
            emptyMessage: s.t('noVisitData'),
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('revenueChartTitle'),
          icon: Icons.show_chart_rounded,
          child: AnalyticsBarChart(
            points: data.revenueOverTime
                .map(
                  (p) => MenuAnalyticsViewsPoint(
                    date: p.date,
                    count: p.amount.round(),
                  ),
                )
                .toList(),
            locale: locale,
            emptyMessage: s.t('noRevenueData'),
            barColor: const Color(0xFF10B981),
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('peakHoursTitle'),
          hint: s.t('peakHoursHint'),
          icon: Icons.schedule_rounded,
          child: _PeakHoursChart(
            points: data.peakHours,
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('orderStatusTitle'),
          hint: s.t('orderStatusHint'),
          icon: Icons.receipt_long_outlined,
          child: _StatusBreakdown(
            items: data.orderStatusBreakdown,
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('topTablesTitle'),
          hint: s.t('topTablesHint'),
          icon: Icons.table_bar_outlined,
          child: AnalyticsRankedList(
            items: _topTables(data.topTables, currency, locale),
            emptyMessage: s.t('noTableData'),
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('topCategoriesTitle'),
          hint: s.t('topCategoriesHint'),
          icon: Icons.category_outlined,
          child: AnalyticsRankedList(
            items: _topCategories(data.topCategories, locale),
            emptyMessage: s.t('noCategoryData'),
            locale: locale,
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('viewToOrderGapTitle'),
          hint: s.t('viewToOrderGapHint'),
          icon: Icons.visibility_outlined,
          child: _GapItemsList(
            items: data.viewToOrderGap,
            locale: locale,
            emptyMessage: s.t('noGapData'),
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('deadItemsTitle'),
          hint: s.t('deadItemsHint'),
          icon: Icons.fastfood_outlined,
          child: _DeadItemsList(
            items: data.deadItems,
            locale: locale,
            emptyMessage: s.t('noDeadItems'),
          ),
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('staffPerformanceTitle'),
          hint: s.t('staffPerformanceHint'),
          icon: Icons.insights_rounded,
          child: AnalyticsRankedList(
            items: _staffItems(data.staffPerformance),
            emptyMessage: s.t('noStaffData'),
            locale: locale,
          ),
        ),
        if (data.adMetrics != null) ...[
          const SizedBox(height: 12),
          AnalyticsSectionCard(
            title: s.t('adMetricsTitle'),
            hint: s.t('adMetricsHint'),
            icon: Icons.visibility_outlined,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnalyticsMetricsGrid(
                  items: [
                    AnalyticsMetricItem(
                      id: 'imp',
                      label: s.t('adImpressions'),
                      value: formatLocaleNumber(
                        (data.adMetrics!['totalImpressions'] as num?) ?? 0,
                        locale,
                      ),
                      tone: AnalyticsMetricTone.sky,
                    ),
                    AnalyticsMetricItem(
                      id: 'clk',
                      label: s.t('adClicks'),
                      value: formatLocaleNumber(
                        (data.adMetrics!['totalClicks'] as num?) ?? 0,
                        locale,
                      ),
                      tone: AnalyticsMetricTone.amber,
                    ),
                    AnalyticsMetricItem(
                      id: 'ctr',
                      label: s.t('adCtr'),
                      value:
                          '${(data.adMetrics!['averageCtr'] as num?) ?? 0}%',
                      tone: AnalyticsMetricTone.emerald,
                    ),
                  ],
                  columns: 2,
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () =>
                      context.push('/menus/$menuId/advertisements'),
                  child: Text(s.t('viewAdsPage')),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

List<AnalyticsMetricItem> _freeBasicMetrics({
  required AppStrings s,
  required MenuAnalyticsResponse analytics,
  required int displayTotalViews,
  required int activeItemsRate,
  required String locale,
}) {
  final summary = analytics.summary;
  return [
    AnalyticsMetricItem(
      id: 'views',
      label: s.t('totalViews'),
      value: formatLocaleNumber(
        summary.totalViews > 0 ? summary.totalViews : displayTotalViews,
        locale,
      ),
      tone: AnalyticsMetricTone.amber,
    ),
    AnalyticsMetricItem(
      id: 'today',
      label: s.t('viewsToday'),
      value: formatLocaleNumber(summary.viewsToday, locale),
      tone: AnalyticsMetricTone.orange,
    ),
    AnalyticsMetricItem(
      id: 'week',
      label: s.t('viewsThisWeek'),
      value: formatLocaleNumber(summary.viewsThisWeek, locale),
      tone: AnalyticsMetricTone.sky,
    ),
    AnalyticsMetricItem(
      id: 'active',
      label: s.t('activeItemsRate'),
      value: '$activeItemsRate%',
      tone: AnalyticsMetricTone.primary,
    ),
  ];
}

List<AnalyticsMetricItem> _summaryMetrics({
  required AppStrings s,
  required MenuAnalyticsResponse analytics,
  required int displayTotalViews,
  required int activeItemsRate,
  required int tablesCount,
  required int totalOrders,
  required String locale,
  required String currency,
}) {
  final summary = analytics.summary;
  final orders = summary.totalOrders ?? totalOrders;

  return [
    AnalyticsMetricItem(
      id: 'views',
      label: s.t('totalViews'),
      value: formatLocaleNumber(
        summary.totalViews > 0 ? summary.totalViews : displayTotalViews,
        locale,
      ),
      tone: AnalyticsMetricTone.amber,
    ),
    AnalyticsMetricItem(
      id: 'today',
      label: s.t('viewsToday'),
      value: formatLocaleNumber(summary.viewsToday, locale),
      tone: AnalyticsMetricTone.orange,
    ),
    AnalyticsMetricItem(
      id: 'week',
      label: s.t('viewsThisWeek'),
      value: formatLocaleNumber(summary.viewsThisWeek, locale),
      tone: AnalyticsMetricTone.sky,
    ),
    AnalyticsMetricItem(
      id: 'orders',
      label: s.t('totalOrders'),
      value: formatLocaleNumber(orders, locale),
      tone: AnalyticsMetricTone.emerald,
    ),
    AnalyticsMetricItem(
      id: 'conversion',
      label: s.t('conversionRate'),
      value: '${summary.conversionRate ?? 0}%',
      tone: AnalyticsMetricTone.purple,
    ),
    AnalyticsMetricItem(
      id: 'aov',
      label: s.t('averageOrderValue'),
      value: formatMenuCurrency(
        summary.averageOrderValue ?? 0,
        currency,
        locale,
      ),
      tone: AnalyticsMetricTone.primary,
    ),
    AnalyticsMetricItem(
      id: 'revToday',
      label: s.t('revenueToday'),
      value: formatMenuCurrency(summary.revenueToday ?? 0, currency, locale),
      tone: AnalyticsMetricTone.emerald,
    ),
    AnalyticsMetricItem(
      id: 'revWeek',
      label: s.t('revenueThisWeek'),
      value: formatMenuCurrency(summary.revenueThisWeek ?? 0, currency, locale),
      tone: AnalyticsMetricTone.sky,
    ),
    AnalyticsMetricItem(
      id: 'active',
      label: s.t('activeItemsRate'),
      value: '$activeItemsRate%',
      tone: AnalyticsMetricTone.slate,
    ),
    AnalyticsMetricItem(
      id: 'tables',
      label: s.t('tablesCount'),
      value: formatLocaleNumber(tablesCount, locale),
      tone: AnalyticsMetricTone.slate,
    ),
  ];
}

List<MenuAnalyticsRankedItem> _topTables(
  List<Map<String, dynamic>> tables,
  String currency,
  String locale,
) {
  return [
    for (var i = 0; i < tables.length; i++)
      MenuAnalyticsRankedItem(
        id: 'tbl-$i',
        label:
            '${tables[i]['tableNumber'] ?? '—'} · ${formatMenuCurrency((tables[i]['revenue'] as num?) ?? 0, currency, locale)}',
        count: (tables[i]['orders'] as num?)?.toInt() ?? 0,
      ),
  ];
}

List<MenuAnalyticsRankedItem> _topCategories(
  List<Map<String, dynamic>> categories,
  String locale,
) {
  return [
    for (final cat in categories)
      MenuAnalyticsRankedItem(
        id: cat['id'] ?? cat['name'] ?? '',
        label: getAnalyticsItemName(cat, locale),
        count: (cat['orders'] as num?)?.toInt() ?? 0,
      ),
  ];
}

List<MenuAnalyticsRankedItem> _staffItems(List<Map<String, dynamic>> staff) {
  return [
    for (var i = 0; i < staff.length; i++)
      MenuAnalyticsRankedItem(
        id: 'staff-$i',
        label: staff[i]['name']?.toString() ?? '—',
        count: (staff[i]['ordersHandled'] as num?)?.toInt() ?? 0,
      ),
  ];
}

class _PeakHoursChart extends StatelessWidget {
  const _PeakHoursChart({required this.points, required this.locale});

  final List<Map<String, dynamic>> points;
  final String locale;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    final parsed = points
        .map(
          (p) => (
            hour: (p['hour'] as num?)?.toInt() ?? 0,
            count: (p['count'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
    final max = parsed.map((p) => p.count).fold<int>(1, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 150,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in parsed) ...[
              SizedBox(
                width: 34,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${point.count}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF97316),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 80,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 24,
                          height: (point.count / max).clamp(0.08, 1.0) * 80,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316).withValues(alpha: 0.82),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatHour(point.hour, locale),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
            ],
          ],
        ),
      ),
    );
  }

  String _formatHour(int hour, String locale) {
    final dt = DateTime(2000, 1, 1, hour);
    return DateFormat.jm(locale == 'ar' ? 'ar' : 'en').format(dt);
  }
}

class _StatusBreakdown extends StatelessWidget {
  const _StatusBreakdown({required this.items, required this.locale});

  final List<Map<String, dynamic>> items;
  final String locale;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final parsed = items
        .map(
          (item) => (
            status: item['status']?.toString() ?? '',
            label: locale == 'ar'
                ? item['labelAr']?.toString() ??
                    item['status']?.toString() ??
                    '—'
                : item['labelEn']?.toString() ??
                    item['status']?.toString() ??
                    '—',
            count: (item['count'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
    final total = parsed.fold<int>(0, (sum, item) => sum + item.count);
    final safeTotal = total > 0 ? total : 1;

    Color colorFor(String status) => switch (status) {
          'completed' => const Color(0xFF10B981),
          'pending' => const Color(0xFFF59E0B),
          'cancelled' => const Color(0xFFEF4444),
          _ => AppColors.textSubtle,
        };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                for (final item in parsed)
                  Expanded(
                    flex: item.count > 0 ? item.count : 1,
                    child: Container(color: colorFor(item.status)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final item in parsed) ...[
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colorFor(item.status),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${formatLocaleNumber(item.count, locale)} (${((item.count / safeTotal) * 100).round()}%)',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _GapItemsList extends StatelessWidget {
  const _GapItemsList({
    required this.items,
    required this.locale,
    required this.emptyMessage,
  });

  final List<Map<String, dynamic>> items;
  final String locale;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in items) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFDE68A).withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  getAnalyticsItemName(item, locale),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatLocaleNumber((item['views'] as num?) ?? 0, locale)} · ${(item['orders'] as num?) ?? 0} ${locale == 'ar' ? 'طلب' : 'orders'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _DeadItemsList extends StatelessWidget {
  const _DeadItemsList({
    required this.items,
    required this.locale,
    required this.emptyMessage,
  });

  final List<Map<String, dynamic>> items;
  final String locale;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              getAnalyticsItemName(item, locale),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}
