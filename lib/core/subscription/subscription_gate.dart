import '../../shared/models/auth_user.dart';
import '../l10n/app_strings.dart';
import 'plan_capabilities.dart';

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

/// Mirrors web `src/lib/subscriptionMenus.ts` — `isProSubscription`.
bool isProSubscription(SubscriptionInfo? subscription) {
  if (subscription == null) return false;
  final name = subscription.planName.toLowerCase().trim();
  return name == 'pro';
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

/// Resolves the effective [PlanCapabilities] for the current subscription,
/// falling back to free-tier defaults when there is no active subscription.
PlanCapabilities resolveCapabilities(SubscriptionInfo? subscription) {
  return subscription?.resolvedCapabilities ?? PlanCapabilities.freeDefaults;
}

/// Mirrors web `DashboardSidebar.isItemLocked`, but resolves against the
/// granular [PlanCapabilities] instead of a blanket free/pro check so
/// Custom plans unlock exactly what their capabilities grant.
///
/// Every branch is derived from a backend capability or numeric limit — plan
/// names must never decide feature access.
bool isProFeatureLocked(SubscriptionInfo? subscription, ProFeatureKey feature) {
  final caps = resolveCapabilities(subscription);
  return switch (feature) {
    ProFeatureKey.tables => !caps.tableOrderingQr,
    ProFeatureKey.orders => !caps.tableOrderingQr,
    // Express has no capability for basic delivery orders (only
    // `advancedDeliveryMaps` for the map UI), so the screen stays reachable on
    // every plan and the map surfaces gate on the capability instead.
    ProFeatureKey.deliveryOrders => false,
    ProFeatureKey.staff => !caps.staffAndTables,
    // `maxAdsPerMenu`: 0 locks the feature, -1 is unlimited, any positive
    // number is enforced per menu by the advertisements screen.
    ProFeatureKey.advertisements => caps.maxAdsPerMenu == 0,
  };
}

/// Ad slots granted by the plan for one menu; `null` means unlimited.
int? resolveMaxAdsPerMenu(SubscriptionInfo? subscription) {
  final caps = resolveCapabilities(subscription);
  return caps.unlimitedAds ? null : caps.maxAdsPerMenu;
}

/// Whether another advertisement fits in the plan for this menu.
bool canCreateAdvertisement(
  SubscriptionInfo? subscription, {
  required int currentCount,
}) {
  final limit = resolveMaxAdsPerMenu(subscription);
  if (limit == null) return true;
  return currentCount < limit;
}

/// Delivery zone maps / map pickers (Express `advancedDeliveryMaps`).
bool canUseAdvancedDeliveryMaps(SubscriptionInfo? subscription) {
  return resolveCapabilities(subscription).advancedDeliveryMaps;
}

/// PRO badge only when the item is locked for the current plan (web sidebar).
bool showProBadgeForFeature(
  SubscriptionInfo? subscription,
  ProFeatureKey feature,
) {
  return isProFeatureLocked(subscription, feature);
}

/// Effective max menus for the account, honoring `effectiveMaxMenus` /
/// purchased `extraMenus` when present (mirrors web `resolvedMaxMenus`).
int resolveMaxMenus(SubscriptionInfo? subscription) {
  return subscription?.resolvedMaxMenus ?? 1;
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
