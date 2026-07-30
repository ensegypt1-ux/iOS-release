/// Default Pro extra-menu monthly unit price (EGP) — mirrors web
/// `getExtraMenuMonthlyPrice` and backend `EXTRA_MENU_PRICE_EGP`.
const double kDefaultExtraMenuPriceEgp = 20;

/// Resolves the display unit price from `GET /owner/user/subscription`.
///
/// Prefer API [extraMenuPrice]; fall back to [kDefaultExtraMenuPriceEgp]
/// (same as web). Never returns 0 for a missing field — that caused the
/// Flutter "0 EGP" bug when `/auth/me` omitted the price.
double resolveExtraMenuUnitPrice(num? extraMenuPrice) {
  if (extraMenuPrice == null) return kDefaultExtraMenuPriceEgp;
  final value = extraMenuPrice.toDouble();
  if (!value.isFinite || value <= 0) return kDefaultExtraMenuPriceEgp;
  return value;
}
