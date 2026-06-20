import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../data/pricing_comparison_data.dart';
import 'pricing_value_cell.dart';
import 'subscription_ui_tokens.dart';

/// Free vs Pro feature comparison — Custom plan is shown in a separate card below.
class PricingComparisonTable extends StatelessWidget {
  const PricingComparisonTable({
    super.key,
    required this.s,
    required this.rows,
    required this.currentPlanKey,
  });

  final AppStrings s;
  final List<PricingComparisonRow> rows;
  final String currentPlanKey;

  @override
  Widget build(BuildContext context) {
    final sections = kMobileComparisonSections;
    final sectionTitles = {
      for (final section in sections)
        section.startRowId: s.t(section.titleKey),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('pricingCompareTitle'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
        ),
        const SizedBox(height: SubSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PlanHeaderRow(s: s, currentPlanKey: currentPlanKey),
                for (var i = 0; i < rows.length; i++) ...[
                  if (sectionTitles.containsKey(rows[i].id))
                    _SectionHeader(title: sectionTitles[rows[i].id]!),
                  _ComparisonDataRow(row: rows[i], s: s),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanHeaderRow extends StatelessWidget {
  const _PlanHeaderRow({
    required this.s,
    required this.currentPlanKey,
  });

  final AppStrings s;
  final String currentPlanKey;

  @override
  Widget build(BuildContext context) {
    final plans = [
      (PricingPlanId.free, s.t('planFree')),
      (PricingPlanId.pro, s.t('pricingPlanProName')),
    ];

    return Container(
      color: AppColors.pageBackground,
      padding: const EdgeInsets.symmetric(vertical: SubSpacing.sm),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: SubSpacing.sm),
              child: Text(
                s.t('pricingColumnFeature'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      color: AppColors.textSubtle,
                    ),
              ),
            ),
          ),
          for (final (planId, label) in plans)
            Expanded(
              flex: 2,
              child: _PlanHeaderCell(
                label: label,
                highlighted: planId == PricingPlanId.pro,
                isCurrent: currentPlanKey == planId.name ||
                    (planId == PricingPlanId.free && currentPlanKey.isEmpty),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanHeaderCell extends StatelessWidget {
  const _PlanHeaderCell({
    required this.label,
    required this.highlighted,
    required this.isCurrent,
  });

  final String label;
  final bool highlighted;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: highlighted
            ? AppColors.accentPurple.withValues(alpha: 0.08)
            : Colors.transparent,
        border: highlighted
            ? Border.all(
                color: AppColors.accentPurple.withValues(alpha: 0.2),
              )
            : null,
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                  height: 1.2,
                  color: highlighted
                      ? AppColors.accentPurple
                      : AppColors.textPrimary,
                ),
          ),
          if (isCurrent) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accentPurple.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '•',
                style: TextStyle(
                  color: AppColors.accentPurple,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: SubSpacing.sm,
        vertical: SubSpacing.xs,
      ),
      color: AppColors.pageBackground,
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              fontSize: 10,
              color: AppColors.textSubtle,
            ),
      ),
    );
  }
}

class _ComparisonDataRow extends StatelessWidget {
  const _ComparisonDataRow({
    required this.row,
    required this.s,
  });

  final PricingComparisonRow row;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: SubSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: SubSpacing.sm,
                end: SubSpacing.xxs,
              ),
              child: Text(
                row.label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      height: 1.25,
                      color: AppColors.textSecondary,
                    ),
              ),
            ),
          ),
          for (final planId in kComparisonTablePlanOrder)
            Expanded(
              flex: 2,
              child: Center(
                child: PricingValueCell(
                  value: row.valueFor(planId),
                  s: s,
                  compact: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
