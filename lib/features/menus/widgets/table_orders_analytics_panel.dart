import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu_analytics.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_analytics_utils.dart';
import 'menu_analytics_widgets.dart';

class TableOrdersAnalyticsPanel extends StatelessWidget {
  const TableOrdersAnalyticsPanel({
    super.key,
    required this.analytics,
    required this.loading,
    required this.s,
    required this.locale,
    this.menuCurrency,
    required this.period,
    this.ordersToday = 0,
    this.onPeriodChange,
  });

  final MenuAnalyticsResponse? analytics;
  final bool loading;
  final AppStrings s;
  final String locale;
  final String? menuCurrency;
  final String period;
  final int ordersToday;
  final ValueChanged<String>? onPeriodChange;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: AnalyticsInsightsSkeleton(),
      );
    }

    final data = analytics;
    if (data == null) return const SizedBox.shrink();

    final summary = data.summary;
    final currency = resolveMenuCurrency(
      summaryCurrency: summary.currency,
      menuCurrency: menuCurrency,
    );

    final ordersChartPoints = data.revenueOverTime
        .map(
          (p) => MenuAnalyticsViewsPoint(
            date: p.date,
            count: p.amount.round(),
          ),
        )
        .toList();

    final topItems = data.topOrderedItems
        .map(
          (item) => MenuAnalyticsRankedItem(
            id: item['menuItemId'] ?? item['id'] ?? '',
            label: item['name']?.toString() ?? '—',
            count: (item['count'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onPeriodChange != null)
          AnalyticsPeriodTabs(
            period: period,
            onChanged: onPeriodChange!,
            labels: {
              '7d': s.t('period7d'),
              '30d': s.t('period30d'),
              '90d': s.t('period90d'),
            },
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetricChip(
              label: s.t('tableOrdersTotalOrders'),
              value: '${summary.totalOrders ?? 0}',
              icon: Icons.receipt_long_outlined,
            ),
            _MetricChip(
              label: s.t('tableOrdersToday'),
              value: '$ordersToday',
              icon: Icons.today_outlined,
            ),
            _MetricChip(
              label: s.t('tableOrdersRevenue'),
              value: formatMenuCurrency(
                summary.revenueThisWeek ?? summary.revenueToday ?? 0,
                currency,
                locale,
              ),
              icon: Icons.payments_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnalyticsSectionCard(
          title: s.t('tableOrdersRevenueChart'),
          icon: Icons.show_chart_rounded,
          child: AnalyticsBarChart(
            points: ordersChartPoints,
            locale: locale,
            emptyMessage: s.t('tableOrdersChartEmpty'),
            barColor: AppColors.accentPurple,
          ),
        ),
        if (data.orderStatusBreakdown.isNotEmpty) ...[
          const SizedBox(height: 12),
          AnalyticsSectionCard(
            title: s.t('tableOrdersByStatus'),
            icon: Icons.pie_chart_outline_rounded,
            child: Column(
              children: [
                for (final row in data.orderStatusBreakdown)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            orderStatusLabel(
                              row['status']?.toString() ?? '',
                              locale,
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          '${row['count'] ?? 0}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (topItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          AnalyticsSectionCard(
            title: s.t('tableOrdersTopItems'),
            icon: Icons.restaurant_menu_outlined,
            child: Column(
              children: [
                for (final item in topItems.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(item.label)),
                        Text(
                          '${item.count}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (data.topTables.isNotEmpty) ...[
          const SizedBox(height: 12),
          AnalyticsSectionCard(
            title: s.t('tableOrdersTopTables'),
            icon: Icons.table_bar_outlined,
            child: Column(
              children: [
                for (final row in data.topTables.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            row['tableNumber']?.toString() ??
                                row['label']?.toString() ??
                                '—',
                          ),
                        ),
                        Text(
                          '${row['orders'] ?? row['count'] ?? 0}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  String orderStatusLabel(String status, String locale) {
    final isAr = locale == 'ar';
    return switch (status.toLowerCase()) {
      'confirmed' => isAr ? 'مؤكد' : 'Confirmed',
      'prepared' => isAr ? 'جاهز' : 'Prepared',
      'delivered' => isAr ? 'تم التسليم' : 'Delivered',
      'cancelled' => isAr ? 'ملغي' : 'Cancelled',
      'pending' => isAr ? 'قيد الانتظار' : 'Pending',
      _ => status.isEmpty ? '—' : status,
    };
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.accentPurple),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
