import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../data/pricing_comparison_data.dart';
import '../utils/format_egp_price.dart';
import '../utils/pro_pricing_resolver.dart';
import 'pro_billing_toggle.dart';
import 'subscription_compact_cta.dart';
import 'subscription_ui_tokens.dart';

/// Compact, conversion-focused Pro offer card for the owner subscription screen.
class PricingProConversionCard extends StatelessWidget {
  const PricingProConversionCard({
    super.key,
    required this.s,
    required this.pricing,
    required this.highlightRows,
    required this.proBillingChoice,
    required this.onProBillingChange,
    required this.isCurrentPro,
    required this.canUpgrade,
    required this.onViewAllFeatures,
    required this.featuresExpanded,
    this.voucherDiscountedPrice,
    this.voucherOriginalPrice,
  });

  final AppStrings s;
  final ResolvedProPricing pricing;
  final List<PricingComparisonRow> highlightRows;
  final ProBillingChoice proBillingChoice;
  final ValueChanged<ProBillingChoice> onProBillingChange;
  final bool isCurrentPro;
  final bool canUpgrade;
  final VoidCallback onViewAllFeatures;
  final bool featuresExpanded;
  final double? voucherDiscountedPrice;
  final double? voucherOriginalPrice;

  @override
  Widget build(BuildContext context) {
    final isMonthly = proBillingChoice == ProBillingChoice.monthly;
    final perLabel = isMonthly ? s.t('perMonth') : s.t('perYear');
    final hasVoucherDiscount = voucherDiscountedPrice != null &&
        voucherOriginalPrice != null &&
        voucherDiscountedPrice! < voucherOriginalPrice!;
    final showIntro = canUpgrade &&
        !hasVoucherDiscount &&
        pricing.showIntroFor(proBillingChoice);
    final checkoutAmount = pricing.checkoutAmountFor(proBillingChoice);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.28),
          width: 1.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.accentPurple.withValues(alpha: 0.07),
            Colors.white,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPurple.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    s.t('mostPopular'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  s.t('pricingPlanProName'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentPurple.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (canUpgrade) ...[
              ProBillingToggle(
                billingChoice: proBillingChoice,
                onBillingChange: onProBillingChange,
                priceMonthly: pricing.priceMonthly,
                priceYearly: pricing.priceYearly,
                firstMonthlyPrice: pricing.firstMonthlyPrice,
                firstYearlyPrice: pricing.firstYearlyPrice,
                s: s,
                compact: true,
              ),
              const SizedBox(height: 4),
            ],
            const SizedBox(height: 8),
            if (hasVoucherDiscount) ...[
                _PriceRow(
                  amount: voucherDiscountedPrice!,
                  perLabel: '${s.t('currencyEgp')}$perLabel',
                  large: true,
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatEgpPrice(voucherOriginalPrice!)} ${s.t('currencyEgp')}$perLabel',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSubtle,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ] else if (showIntro) ...[
                _OfferBadge(
                  label: pricing.introOfferBadgeLabel(s, proBillingChoice),
                ),
                const SizedBox(height: 8),
                _PriceRow(
                  amount: checkoutAmount,
                  perLabel: '${s.t('currencyEgp')}$perLabel',
                  large: true,
                ),
                const SizedBox(height: 4),
                Text(
                  pricing.introThenLabel(s, proBillingChoice),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentPurple,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  pricing.introOfferNote(s, proBillingChoice),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textSubtle,
                        fontSize: 11,
                        height: 1.3,
                      ),
                ),
              ] else ...[
                _RegularPriceDisplay(
                  s: s,
                  price: checkoutAmount,
                  perLabel: perLabel,
                ),
              ],
            const SizedBox(height: 12),
            Text(
              s.t('pricingTopBenefitsTitle'),
              style: subSectionLabel(context),
            ),
            const SizedBox(height: 6),
            ...highlightRows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _benefitLabel(row),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onViewAllFeatures,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    featuresExpanded
                        ? s.t('pricingHideAllFeatures')
                        : s.t('pricingViewAllFeatures'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    featuresExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                  ),
                ],
              ),
            ),
            if (isCurrentPro) ...[
              const SizedBox(height: 4),
              SubscriptionCurrentBadge(label: s.t('currentPlan')),
            ],
          ],
        ),
      ),
    );
  }

  String _benefitLabel(PricingComparisonRow row) {
    final pro = row.pro;
    if (pro is bool && pro) return row.label;
    if (pro is num) return '${row.label}: $pro';
    if (pro is String && pro.trim().isNotEmpty) return pro;
    return row.label;
  }
}

class _OfferBadge extends StatelessWidget {
  const _OfferBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department_rounded,
              size: 16, color: Color(0xFFD97706)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFFB45309),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.amount,
    required this.perLabel,
    this.large = false,
  });

  final double amount;
  final String perLabel;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          formatEgpPrice(amount),
          style: TextStyle(
            fontSize: large ? 36 : 32,
            fontWeight: FontWeight.w900,
            height: 1,
            letterSpacing: large ? -1 : 0,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          perLabel,
          style: TextStyle(
            fontSize: large ? 14 : 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RegularPriceDisplay extends StatelessWidget {
  const _RegularPriceDisplay({
    required this.s,
    required this.price,
    required this.perLabel,
  });

  final AppStrings s;
  final double price;
  final String perLabel;

  @override
  Widget build(BuildContext context) {
    return _PriceRow(
      amount: price,
      perLabel: '${s.t('currencyEgp')}$perLabel',
    );
  }
}
