import 'package:ens_owner_app/core/l10n/app_strings.dart';
import 'package:ens_owner_app/features/subscription/models/plan.dart';
import 'package:ens_owner_app/features/subscription/utils/pro_pricing_resolver.dart';
import 'package:ens_owner_app/features/subscription/widgets/pro_billing_toggle.dart';
import 'package:flutter_test/flutter_test.dart';

PlanModel _proPlan({
  double priceMonthly = 499,
  double priceYearly = 5988,
  double? firstMonthlyPrice,
  double? firstYearlyPrice,
  bool? eligibleFirstMonthly,
  bool? eligibleFirstYearly,
}) {
  return PlanModel(
    id: 2,
    name: 'Pro',
    description: 'Pro plan',
    priceMonthly: priceMonthly,
    priceYearly: priceYearly,
    maxMenus: 4,
    maxProductsPerMenu: 200,
    allowCustomDomain: false,
    hasAds: true,
    features: const ['Feature'],
    firstMonthlyPrice: firstMonthlyPrice,
    firstYearlyPrice: firstYearlyPrice,
    eligibleFirstMonthly: eligibleFirstMonthly,
    eligibleFirstYearly: eligibleFirstYearly,
  );
}

void main() {
  group('ResolvedProPricing', () {
    test('uses API intro prices when eligible', () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(
          firstMonthlyPrice: 99,
          firstYearlyPrice: 5489,
          eligibleFirstMonthly: true,
          eligibleFirstYearly: true,
        ),
        canUpgrade: true,
      );

      expect(pricing.showMonthlyIntro, isTrue);
      expect(pricing.checkoutAmountFor(ProBillingChoice.monthly), 99);
      expect(pricing.showYearlyIntro, isTrue);
      expect(pricing.firstYearlyPrice, 5489);
      expect(pricing.checkoutAmountFor(ProBillingChoice.yearly), 5489);
    });

    test('uses static yearly intro when API yearly price matches full rate', () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(firstYearlyPrice: 5988),
        canUpgrade: true,
      );

      expect(pricing.showYearlyIntro, isTrue);
      expect(pricing.firstYearlyPrice, 5489);
      expect(pricing.checkoutAmountFor(ProBillingChoice.yearly), 5489);
    });

    test('uses static monthly intro when API monthly price matches full rate', () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(firstMonthlyPrice: 499),
        canUpgrade: true,
      );

      expect(pricing.showMonthlyIntro, isTrue);
      expect(pricing.firstMonthlyPrice, 99);
      expect(pricing.checkoutAmountFor(ProBillingChoice.monthly), 99);
    });

    test('does not show intro when user is explicitly ineligible', () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(eligibleFirstMonthly: false, eligibleFirstYearly: false),
        canUpgrade: true,
      );

      expect(pricing.firstMonthlyPrice, isNull);
      expect(pricing.showMonthlyIntro, isFalse);
      expect(pricing.checkoutAmountFor(ProBillingChoice.monthly), 499);
      expect(pricing.firstYearlyPrice, isNull);
      expect(pricing.showYearlyIntro, isFalse);
    });

    test('does not show intro when API sends intro price but user is ineligible',
        () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(firstMonthlyPrice: 99, eligibleFirstMonthly: false),
        canUpgrade: true,
      );

      expect(pricing.showMonthlyIntro, isFalse);
      expect(pricing.checkoutAmountFor(ProBillingChoice.monthly), 499);
    });

    test('does not show intro offers when applyIntroOffers is false', () {
      final pricing = ResolvedProPricing.fromPlan(
        _proPlan(),
        canUpgrade: true,
        applyIntroOffers: false,
      );

      expect(pricing.showMonthlyIntro, isFalse);
      expect(pricing.showYearlyIntro, isFalse);
    });

    test('intro badge uses localized monthly and yearly keys', () {
      final monthlyPricing =
          ResolvedProPricing.fromPlan(_proPlan(), canUpgrade: true);
      final badge = monthlyPricing.introOfferBadgeLabel(
        AppStrings('en'),
        ProBillingChoice.monthly,
      );
      expect(badge, contains('Limited time'));
      expect(badge, contains('99'));
      expect(badge, isNot(contains('pricingOfferBadge')));
    });
  });
}
