import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../utils/format_egp_price.dart';
import 'subscription_ui_tokens.dart';

/// Extra-menus purchase card shown to Pro users — mirrors web "Buy extra
/// menus" panel. Lets the owner pick a quantity and start checkout.
///
/// [unitPrice] must come from `GET /owner/user/subscription`
/// (`extraMenuPrice`, with web-parity fallback of 20) — never from `/auth/me`.
class SubscriptionExtraMenusCard extends StatelessWidget {
  const SubscriptionExtraMenusCard({
    super.key,
    required this.s,
    required this.unitPrice,
    required this.currentExtraMenus,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onBuy,
    required this.isLoading,
    this.canPurchase = true,
  });

  final AppStrings s;
  final double unitPrice;
  final int currentExtraMenus;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onBuy;
  final bool isLoading;
  /// When false (pricing still resolving / failed without fallback), Buy is disabled.
  final bool canPurchase;

  @override
  Widget build(BuildContext context) {
    final total = unitPrice * quantity;
    final buyEnabled = canPurchase && !isLoading && unitPrice > 0;

    return Container(
      padding: const EdgeInsets.all(SubSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border),
        boxShadow: SubShadows.card(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.softPurple,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_business_outlined,
                  size: 18,
                  color: AppColors.accentPurple,
                ),
              ),
              const SizedBox(width: SubSpacing.xs),
              Expanded(
                child: Text(
                  s.t('extraMenusTitle'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s
                .t('extraMenusSubtitle')
                .replaceAll('{count}', '$currentExtraMenus'),
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: SubSpacing.sm),
          Row(
            children: [
              Text(
                s.t('extraMenusQuantityLabel'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              _StepperButton(
                icon: Icons.remove_rounded,
                onTap: buyEnabled && quantity > 1
                    ? () => onQuantityChanged(quantity - 1)
                    : null,
              ),
              Container(
                width: 40,
                alignment: Alignment.center,
                child: Text(
                  '$quantity',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                onTap: buyEnabled && quantity < 50
                    ? () => onQuantityChanged(quantity + 1)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: SubSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(SubRadii.chip),
            ),
            child: Row(
              children: [
                Text(
                  s.t('extraMenusTotalLabel'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  unitPrice > 0
                      ? '${formatEgpPrice(total)} ${s.t('currencyEgp').trim()}'
                      : '—',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentPurple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: SubSpacing.sm),
          FilledButton(
            onPressed: buyEnabled ? onBuy : null,
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(s.t('extraMenusBuyAction')),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppColors.softPurple : AppColors.pageBackground,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            icon,
            size: 16,
            color: enabled ? AppColors.accentPurple : AppColors.textSubtle,
          ),
        ),
      ),
    );
  }
}

/// Downgrade-to-free card shown to Pro users — mirrors web account settings.
class SubscriptionDowngradeCard extends StatelessWidget {
  const SubscriptionDowngradeCard({
    super.key,
    required this.s,
    required this.onDowngrade,
    required this.isLoading,
  });

  final AppStrings s;
  final VoidCallback onDowngrade;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SubSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('downgradeToFreeTitle'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  s.t('downgradeToFreeSubtitle'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: SubSpacing.sm),
          OutlinedButton(
            onPressed: isLoading ? null : onDowngrade,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(s.t('downgradeToFreeAction')),
          ),
        ],
      ),
    );
  }
}
