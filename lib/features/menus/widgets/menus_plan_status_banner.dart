import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
import '../../../shared/models/auth_user.dart';
import '../../../theme/app_theme.dart';

/// Subscription plan + menu quota summary for the menus list header.
class MenusPlanStatusBanner extends StatelessWidget {
  const MenusPlanStatusBanner({
    super.key,
    required this.subscription,
    required this.menuCount,
    required this.maxMenus,
    required this.s,
    this.onUpgrade,
  });

  final SubscriptionInfo? subscription;
  final int menuCount;
  final int maxMenus;
  final AppStrings s;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    final tier = resolveOwnerPlanTier(subscription);
    final planName = ownerPlanDisplayName(subscription, s);
    final usageLabel = s
        .t('menusUsageLabel')
        .replaceAll('{count}', '$menuCount')
        .replaceAll('{max}', '$maxMenus');
    final progress = maxMenus <= 0 ? 0.0 : (menuCount / maxMenus).clamp(0.0, 1.0);
    final isNearLimit = menuCount >= maxMenus;

    final decoration = switch (tier) {
      OwnerPlanTier.pro => BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SubRadii.card + 2),
          border: Border.all(
            color: AppColors.accentPurple.withValues(alpha: 0.18),
          ),
          boxShadow: SubShadows.card(context),
        ),
      OwnerPlanTier.custom => BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SubRadii.card + 2),
          border: Border.all(
            color: AppColors.border,
          ),
          boxShadow: SubShadows.card(context),
        ),
      OwnerPlanTier.free => BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(SubRadii.card + 2),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
          boxShadow: SubShadows.card(context),
        ),
    };

    final planIcon = switch (tier) {
      OwnerPlanTier.pro => Icons.verified_rounded,
      OwnerPlanTier.custom => Icons.workspace_premium_outlined,
      OwnerPlanTier.free => Icons.account_circle_outlined,
    };

    final planAccent = switch (tier) {
      OwnerPlanTier.pro => AppColors.accentPurple,
      OwnerPlanTier.custom => const Color(0xFF334155),
      OwnerPlanTier.free => AppColors.textSecondary,
    };

    return Container(
      decoration: decoration,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: planAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(planIcon, size: 20, color: planAccent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('currentPlanLabel'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSubtle,
                            letterSpacing: 0.3,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      planName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: tier == OwnerPlanTier.pro
                                ? AppColors.accentPurple
                                : AppColors.textPrimary,
                          ),
                    ),
                  ],
                ),
              ),
              if (tier == OwnerPlanTier.pro)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accentPurple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(SubRadii.chip),
                  ),
                  child: Text(
                    s.t('planProBadge'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.accentPurple,
                          fontSize: 10,
                        ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  usageLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isNearLimit
                            ? Colors.amber.shade800
                            : AppColors.textSecondary,
                      ),
                ),
              ),
              if (tier == OwnerPlanTier.free && onUpgrade != null)
                TextButton(
                  onPressed: onUpgrade,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  child: Text(
                    s.t('upgradePlan'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(SubRadii.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: AppColors.border.withValues(alpha: 0.55),
              valueColor: AlwaysStoppedAnimation<Color>(
                isNearLimit
                    ? Colors.amber.shade600
                    : tier == OwnerPlanTier.pro
                        ? AppColors.accentPurple
                        : AppColors.accentPurple.withValues(alpha: 0.65),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void openMenusListUpgrade(BuildContext context, int? firstMenuId) {
  if (firstMenuId == null) return;
  context.push('/menus/$firstMenuId/subscription');
}
