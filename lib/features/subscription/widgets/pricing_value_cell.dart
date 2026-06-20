import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../data/pricing_comparison_data.dart';
import 'subscription_ui_tokens.dart';

class PricingValueCell extends StatelessWidget {
  const PricingValueCell({
    super.key,
    required this.value,
    required this.s,
    this.compact = false,
    this.alignEnd = false,
  });

  final PricingCellValue value;
  final AppStrings s;
  final bool compact;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final child = _buildContent(context);
    if (!alignEnd) return child;
    return Align(alignment: AlignmentDirectional.centerEnd, child: child);
  }

  Widget _buildContent(BuildContext context) {
    if (value is bool) {
      final included = value as bool;
      if (compact) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              included ? Icons.check_rounded : Icons.close_rounded,
              size: 16,
              color: included
                  ? const Color(0xFF059669)
                  : AppColors.textSubtle,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                included ? s.t('pricingYes') : s.t('pricingNo'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: included
                          ? const Color(0xFF047857)
                          : AppColors.textSubtle,
                    ),
              ),
            ),
          ],
        );
      }
      return _IconBadge(included: included);
    }

    final text = value is num ? value.toString() : value.toString();
    return Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: compact ? 13 : 11.5,
            fontWeight: FontWeight.w600,
            height: 1.25,
            color: AppColors.textSecondary,
          ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.included});

  final bool included;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: included
            ? const Color(0xFFD1FAE5)
            : const Color(0xFFFFF1F2),
        border: Border.all(
          color: included
              ? const Color(0xFF6EE7B7)
              : const Color(0xFFFECDD3),
        ),
      ),
      child: Icon(
        included ? Icons.check_rounded : Icons.close_rounded,
        size: 15,
        color: included
            ? const Color(0xFF047857)
            : const Color(0xFFF87171),
      ),
    );
  }
}

class PricingFeatureRow extends StatelessWidget {
  const PricingFeatureRow({
    super.key,
    required this.label,
    required this.value,
    required this.s,
  });

  final String label;
  final PricingCellValue value;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SubSpacing.xs + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    height: 1.3,
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
          const SizedBox(width: SubSpacing.xs),
          Expanded(
            flex: 2,
            child: PricingValueCell(
              value: value,
              s: s,
              compact: true,
              alignEnd: true,
            ),
          ),
        ],
      ),
    );
  }
}
