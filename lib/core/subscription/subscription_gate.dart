import '../../shared/models/auth_user.dart';
import '../l10n/app_strings.dart';

/// Account plan tier for owner UI (mirrors web subscription naming).
enum OwnerPlanTier { free, pro, custom }

/// Mirrors web `SubscriptionPlansSection` custom plan detection.
OwnerPlanTier resolveOwnerPlanTier(SubscriptionInfo? subscription) {
  if (subscription == null) return OwnerPlanTier.free;
  final name = subscription.planName.toLowerCase().trim();
  if (name.contains('custom')) return OwnerPlanTier.custom;
  if (name == 'pro') return OwnerPlanTier.pro;
  if (isFreePlanUser(subscription)) return OwnerPlanTier.free;
  return OwnerPlanTier.custom;
}

String ownerPlanDisplayName(SubscriptionInfo? subscription, AppStrings s) {
  return switch (resolveOwnerPlanTier(subscription)) {
    OwnerPlanTier.free => s.t('planFree'),
    OwnerPlanTier.pro => s.t('planPro'),
    OwnerPlanTier.custom => s.t('planCustom'),
  };
}

/// Whether the owner is on the free tier (used for Pro intro offers).
bool isFreePlanFromDetails({
  int? planId,
  required String planName,
}) {
  final name = planName.toLowerCase().trim();
  if (name == 'pro') return false;
  if (planId == 1) return true;
  if (name == 'free') return true;
  return false;
}

/// Mirrors web `src/lib/subscription.ts` — `isFreePlanUser`.
bool isFreePlanUser(SubscriptionInfo? subscription) {
  if (subscription == null) return false;

  final planName = subscription.planName.toLowerCase().trim();
  if (planName == 'pro') return false;
  if (subscription.planId == 1) return true;
  if (planName == 'free') return true;
  return false;
}

/// Mirrors web `Dashboard/data.ts` `proFeature: true` nav keys.
enum ProFeatureKey {
  tables,
  orders,
  deliveryOrders,
  staff,
  advertisements,
}

const Set<ProFeatureKey> kProOnlyFeatures = {
  ProFeatureKey.tables,
  ProFeatureKey.orders,
  ProFeatureKey.deliveryOrders,
  ProFeatureKey.staff,
  ProFeatureKey.advertisements,
};

bool isProFeature(ProFeatureKey feature) => kProOnlyFeatures.contains(feature);

/// Mirrors web `DashboardSidebar.isItemLocked`.
bool isProFeatureLocked(SubscriptionInfo? subscription, ProFeatureKey feature) {
  return isProFeature(feature) && isFreePlanUser(subscription);
}

/// PRO badge only when the item is locked for the current plan (web sidebar).
bool showProBadgeForFeature(
  SubscriptionInfo? subscription,
  ProFeatureKey feature,
) {
  return isProFeatureLocked(subscription, feature);
}

int resolveMaxMenus(SubscriptionInfo? subscription) {
  return subscription?.maxMenus ?? 1;
}

int resolveMaxProductsPerMenu(SubscriptionInfo? subscription) {
  return subscription?.maxProductsPerMenu ?? 50;
}

/// Pro users may use custom menu logo in QR (web overview rule).
bool canUseCustomQrLogo(SubscriptionInfo? subscription) {
  return !isFreePlanUser(subscription);
}

/// Pro users may change menu logo in settings (web settings rule).
bool canChangeMenuLogo(SubscriptionInfo? subscription) {
  return !isFreePlanUser(subscription);
}

String proFeatureL10nKey(ProFeatureKey feature) {
  return switch (feature) {
    ProFeatureKey.tables => 'proFeatureTables',
    ProFeatureKey.orders => 'proFeatureOrders',
    ProFeatureKey.deliveryOrders => 'proFeatureDeliveryOrders',
    ProFeatureKey.staff => 'proFeatureStaff',
    ProFeatureKey.advertisements => 'proFeatureAdvertisements',
  };
}
