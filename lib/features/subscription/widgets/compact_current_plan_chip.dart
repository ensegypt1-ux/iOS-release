import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import 'subscription_ui_tokens.dart';

/// One-line current plan status — keeps the pricing screen compact.
class CompactCurrentPlanChip extends StatelessWidget {
  const CompactCurrentPlanChip({
    super.key,
    required this.planName,
    required this.s,
    this.status,
  });

  final String planName;
  final AppStrings s;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameKey = planName.toLowerCase().trim();
    final displayName = switch (nameKey) {
      'free' => s.t('planFree'),
      'pro' => s.t('planPro'),
      _ => planName.isNotEmpty ? planName : s.t('planFree'),
    };
    final isPro = nameKey == 'pro';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(SubRadii.chip),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPro ? Icons.verified_rounded : Icons.account_circle_outlined,
            size: 18,
            color: isPro
                ? theme.colorScheme.primary
                : AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${s.t('currentPlanLabel')}: $displayName',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          if (status != null && status!.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                status!,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
