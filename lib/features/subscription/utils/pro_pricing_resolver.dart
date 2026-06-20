import '../../../core/l10n/app_strings.dart';
import '../data/pricing_comparison_data.dart';
import '../models/plan.dart';
import '../widgets/pro_billing_toggle.dart';
import 'format_egp_price.dart';

/// Display and checkout amounts for Pro — single source of truth for UI and payment.
///
/// Intro prices apply when `firstMonthlyPrice` / `firstYearlyPrice` are below the
/// regular rate. Uses API values when valid; falls back to static intro amounts
/// when the user is eligible but the API omits or returns the full rate.
class ResolvedProPricing {
  const ResolvedProPricing({
    required this.priceMonthly,
    required this.priceYearly,
    this.firstMonthlyPrice,
    this.firstYearlyPrice,
    required this.eligibleFirstMonthly,
    required this.eligibleFirstYearly,
  });

  final double priceMonthly;
  final double priceYearly;
  final double? firstMonthlyPrice;
  final double? firstYearlyPrice;
  final bool eligibleFirstMonthly;
  final bool eligibleFirstYearly;

  static bool? _parseBool(Object? raw) {
    if (raw == null) return null;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final text = raw.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return null;
  }

  factory ResolvedProPricing.fromPlan(
    PlanModel? pro, {
    required bool canUpgrade,
    bool applyIntroOffers = true,
  }) {
    final regularMonthly =
        pro != null && pro.priceMonthly > 0 ? pro.priceMonthly : kStaticProMonthlyEgp;
    final regularYearly =
        pro != null && pro.priceYearly > 0 ? pro.priceYearly : kStaticProYearlyEgp;

    if (!canUpgrade || !applyIntroOffers) {
      return ResolvedProPricing(
        priceMonthly: regularMonthly,
        priceYearly: regularYearly,
        eligibleFirstMonthly: false,
        eligibleFirstYearly: false,
      );
    }

    double? introMonthly;
    if (_parseBool(pro?.eligibleFirstMonthly) != false) {
      introMonthly = _resolveIntroPrice(
        fromApi: pro?.firstMonthlyPrice,
        regularPrice: regularMonthly,
        staticIntro: kStaticProFirstMonthlyEgp,
      );
    }

    double? introYearly;
    if (_parseBool(pro?.eligibleFirstYearly) != false) {
      introYearly = _resolveIntroPrice(
        fromApi: pro?.firstYearlyPrice,
        regularPrice: regularYearly,
        staticIntro: kStaticProFirstYearlyEgp,
      );
    }

    return ResolvedProPricing(
      priceMonthly: regularMonthly,
      priceYearly: regularYearly,
      firstMonthlyPrice: introMonthly,
      firstYearlyPrice: introYearly,
      eligibleFirstMonthly: introMonthly != null,
      eligibleFirstYearly: introYearly != null,
    );
  }

  static double? _resolveIntroPrice({
    required double? fromApi,
    required double regularPrice,
    required double staticIntro,
  }) {
    final hasValidApiIntro =
        fromApi != null && fromApi > 0 && fromApi < regularPrice;
    final candidate = hasValidApiIntro ? fromApi : staticIntro;
    if (candidate > 0 && candidate < regularPrice) {
      return candidate;
    }
    return null;
  }

  bool get showMonthlyIntro =>
      firstMonthlyPrice != null && firstMonthlyPrice! < priceMonthly;

  bool get showYearlyIntro =>
      firstYearlyPrice != null && firstYearlyPrice! < priceYearly;

  bool showIntroFor(ProBillingChoice billing) => switch (billing) {
        ProBillingChoice.monthly => showMonthlyIntro,
        ProBillingChoice.yearly => showYearlyIntro,
      };

  /// Amount shown in UI and validated against EasyKash — always use this.
  double checkoutAmountFor(ProBillingChoice billing) {
    return switch (billing) {
      ProBillingChoice.monthly =>
        showMonthlyIntro ? firstMonthlyPrice! : priceMonthly,
      ProBillingChoice.yearly =>
        showYearlyIntro ? firstYearlyPrice! : priceYearly,
    };
  }

  String introOfferBadgeLabel(AppStrings s, ProBillingChoice billing) {
    final price = checkoutAmountFor(billing);
    final key = billing == ProBillingChoice.monthly
        ? 'pricingOfferBadgeMonthly'
        : 'pricingOfferBadgeYearly';
    return s.t(key).replaceAll('{price}', formatEgpPrice(price));
  }

  double regularPriceFor(ProBillingChoice billing) => switch (billing) {
        ProBillingChoice.monthly => priceMonthly,
        ProBillingChoice.yearly => priceYearly,
      };

  String introThenLabel(AppStrings s, ProBillingChoice billing) {
    final regular = formatEgpPrice(regularPriceFor(billing));
    return switch (billing) {
      ProBillingChoice.monthly =>
        s.t('pricingThenMonthly').replaceAll('{price}', regular),
      ProBillingChoice.yearly =>
        s.t('pricingThenYearly').replaceAll('{price}', regular),
    };
  }

  String introOfferNote(AppStrings s, ProBillingChoice billing) =>
      switch (billing) {
        ProBillingChoice.monthly => s.t('pricingIntroOfferNote'),
        ProBillingChoice.yearly => s.t('pricingIntroOfferNoteYearly'),
      };
}
