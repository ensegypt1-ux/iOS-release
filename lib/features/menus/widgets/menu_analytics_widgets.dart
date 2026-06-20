import 'package:flutter/material.dart';

import '../data/menu_analytics_utils.dart';
import '../../../shared/models/menu_analytics.dart';
import '../../../theme/app_theme.dart';

enum AnalyticsMetricTone {
  amber,
  emerald,
  primary,
  sky,
  slate,
  orange,
  purple,
}

class AnalyticsMetricItem {
  const AnalyticsMetricItem({
    required this.id,
    required this.label,
    required this.value,
    this.tone = AnalyticsMetricTone.slate,
  });

  final String id;
  final String label;
  final String value;
  final AnalyticsMetricTone tone;
}

class AnalyticsDemoDataBanner extends StatelessWidget {
  const AnalyticsDemoDataBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFF92400E),
          height: 1.35,
        ),
      ),
    );
  }
}

class AnalyticsFreePlanBanner extends StatelessWidget {
  const AnalyticsFreePlanBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      ),
    );
  }
}

class AnalyticsInsightsSkeleton extends StatelessWidget {
  const AnalyticsInsightsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 120,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final cellWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  4,
                  (_) => SizedBox(
                    width: cellWidth,
                    height: 72,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.pageBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class AnalyticsSectionCard extends StatelessWidget {
  const AnalyticsSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.hint,
  });

  final String title;
  final String? hint;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ] else
            const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class AnalyticsMetricsGrid extends StatelessWidget {
  const AnalyticsMetricsGrid({
    super.key,
    required this.items,
    this.columns = 2,
  });

  final List<AnalyticsMetricItem> items;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 10.0;
        final cellWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: cellWidth,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _metricDecoration(item.tone),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class AnalyticsRankedList extends StatelessWidget {
  const AnalyticsRankedList({
    super.key,
    required this.items,
    required this.emptyMessage,
    required this.locale,
  });

  final List<MenuAnalyticsRankedItem> items;
  final String emptyMessage;
  final String locale;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      );
    }

    final max = items.first.count;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _RankedRow(
            rank: i + 1,
            label: items[i].label,
            count: items[i].count,
            max: max,
            locale: locale,
          ),
        ],
      ],
    );
  }
}

class AnalyticsBarChart extends StatelessWidget {
  const AnalyticsBarChart({
    super.key,
    required this.points,
    required this.locale,
    required this.emptyMessage,
    this.barColor = AppColors.primary,
  });

  final List<MenuAnalyticsViewsPoint> points;
  final String locale;
  final String emptyMessage;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    final max = points.map((p) => p.count).fold<int>(1, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 160,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in points) ...[
              SizedBox(
                width: 36,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${point.count}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: barColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 96,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: 28,
                          height: (point.count / max).clamp(0.08, 1.0) * 96,
                          decoration: BoxDecoration(
                            color: barColor.withValues(alpha: 0.82),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatMenuChartDate(point.date, locale),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
    );
  }
}

class AnalyticsChangeBadge extends StatelessWidget {
  const AnalyticsChangeBadge({
    super.key,
    required this.value,
    required this.label,
  });

  final num value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isUp = value > 0;
    final isDown = value < 0;
    final color = isUp
        ? const Color(0xFF059669)
        : isDown
            ? const Color(0xFFDC2626)
            : AppColors.textSecondary;
    final bg = isUp
        ? const Color(0xFFD1FAE5)
        : isDown
            ? const Color(0xFFFEE2E2)
            : AppColors.pageBackground;
    final icon = isUp
        ? Icons.trending_up_rounded
        : isDown
            ? Icons.trending_down_rounded
            : Icons.remove_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '${formatChangePercent(value)} $label',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class AnalyticsPeriodTabs extends StatelessWidget {
  const AnalyticsPeriodTabs({
    super.key,
    required this.period,
    required this.labels,
    required this.onChanged,
  });

  final String period;
  final Map<String, String> labels;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const periods = ['7d', '30d', '90d'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final p in periods)
          Material(
            color: period == p ? AppColors.primary : AppColors.pageBackground,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => onChanged(p),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: period == p ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  labels[p] ?? p,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: period == p ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RankedRow extends StatelessWidget {
  const _RankedRow({
    required this.rank,
    required this.label,
    required this.count,
    required this.max,
    required this.locale,
  });

  final int rank;
  final String label;
  final int count;
  final int max;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final widthFactor = max > 0 ? (count / max).clamp(0.08, 1.0) : 0.08;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$rank',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatLocaleNumber(count, locale),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: widthFactor,
            minHeight: 5,
            backgroundColor: AppColors.pageBackground,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: AppColors.background,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
    boxShadow: AppShadows.card,
  );
}

BoxDecoration _metricDecoration(AnalyticsMetricTone tone) {
  switch (tone) {
    case AnalyticsMetricTone.amber:
      return BoxDecoration(
        color: const Color(0xFFFBBF24).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFFBBF24).withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.emerald:
      return BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.primary:
      return BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.sky:
      return BoxDecoration(
        color: const Color(0xFF0EA5E9).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF0EA5E9).withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.orange:
      return BoxDecoration(
        color: const Color(0xFFF97316).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFF97316).withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.purple:
      return BoxDecoration(
        color: const Color(0xFFA855F7).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFA855F7).withValues(alpha: 0.12),
        ),
      );
    case AnalyticsMetricTone.slate:
      return BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      );
  }
}