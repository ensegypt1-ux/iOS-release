import '../../../config/env.dart';
import '../models/payment_models.dart';

/// Known payment-provider / 3DS host suffixes allowed during an active checkout
/// session (navigation only — never for callback processing).
const Set<String> kPaymentSessionHostSuffixes = {
  'easykash.net',
  'easykash.com',
  'ensmenu.com',
  'ensbot.net',
  'ens.eg',
  // Card networks / common ACS / 3DS vendors
  'visa.com',
  'visa.co.uk',
  'mastercard.com',
  'mastercard.co.uk',
  'americanexpress.com',
  'aexp.com',
  'cardinalcommerce.com',
  'securecode.com',
  'arcot.com',
  'rsa.com',
  'modirum.com',
  'netcetera.com',
  'gpayments.com',
  // Regional processors often used alongside EasyKash
  'paymob.com',
  'paymobsolutions.com',
  'kashier.io',
  'oppwa.com',
  'aciworldwide.com',
};

final RegExp _acsHostPattern = RegExp(
  r'(^|\.)(acs|3ds|3dsecure|securecode|secure-auth|cardinal)\.',
  caseSensitive: false,
);

bool isAboutBlankUrl(String url) {
  final trimmed = url.trim().toLowerCase();
  return trimmed == 'about:blank' || trimmed.startsWith('about:blank?');
}

/// ENS / API hosts that may deliver the payment return callback.
bool isTrustedEnsCallbackHost(String url, {String? apiBaseUrl}) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return false;
  final host = uri.host.toLowerCase();
  if (host.isEmpty) return false;

  final resolvedApiBase = apiBaseUrl ?? kApiBaseUrl;
  final apiHost = Uri.tryParse(resolvedApiBase)?.host.toLowerCase();
  if (apiHost != null && apiHost.isNotEmpty && host == apiHost) return true;

  final assetHost = Uri.tryParse(kAssetPublicBaseUrl)?.host.toLowerCase();
  if (assetHost != null && assetHost.isNotEmpty && host == assetHost) {
    return true;
  }

  // Public ENS surfaces that may host /payment/redirect|callback.
  for (final suffix in {'ensbot.net', 'ensmenu.com', 'ens.eg'}) {
    if (host == suffix || host.endsWith('.$suffix')) return true;
  }
  return false;
}

/// Path-only check for payment return URLs (host must be validated separately).
bool isPaymentCallbackPath(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  final path = uri.path.toLowerCase();
  return path.contains('/payment/callback') ||
      path.contains('/payment/redirect');
}

/// Callback processing: trusted ENS host + expected path only.
/// Never treats the EasyKash checkout host as a callback host by itself.
bool isTrustedPaymentCallbackUrl(
  String url, {
  String? checkoutUrl,
  String? apiBaseUrl,
}) {
  return isTrustedEnsCallbackHost(url, apiBaseUrl: apiBaseUrl) &&
      isPaymentCallbackPath(url);
}

bool _hostMatchesSuffix(String host, String suffix) {
  return host == suffix || host.endsWith('.$suffix');
}

bool _looksLikeAcsHost(String host) => _acsHostPattern.hasMatch(host);

/// Whether [url] may load inside the checkout WebView during payment.
///
/// Allows `about:blank`, the initiate checkout host, known processors / 3DS,
/// and ENS API hosts. Rejects non-HTTPS (except about:blank).
bool isAllowedCheckoutNavigation(
  String url, {
  required String checkoutUrl,
  String? apiBaseUrl,
}) {
  if (isAboutBlankUrl(url)) return true;

  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  if (uri.scheme != 'https') return false;
  final host = uri.host.toLowerCase();
  if (host.isEmpty) return false;

  final checkoutHost = Uri.tryParse(checkoutUrl)?.host.toLowerCase();
  if (checkoutHost != null &&
      checkoutHost.isNotEmpty &&
      (host == checkoutHost || host.endsWith('.$checkoutHost'))) {
    return true;
  }

  final resolvedApiBase = apiBaseUrl ?? kApiBaseUrl;
  final apiHost = Uri.tryParse(resolvedApiBase)?.host.toLowerCase();
  if (apiHost != null && apiHost.isNotEmpty && host == apiHost) return true;

  for (final suffix in kPaymentSessionHostSuffixes) {
    if (_hostMatchesSuffix(host, suffix)) return true;
  }

  if (_looksLikeAcsHost(host)) return true;

  return false;
}

/// Shared HTTPS checkout URL rules before opening [PaymentCheckoutScreen].
bool isValidCheckoutRedirectUrl(String? redirectUrl) {
  final rawUrl = redirectUrl?.trim() ?? '';
  final uri = Uri.tryParse(rawUrl);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Validates Pro initiate payload before opening [PaymentCheckoutScreen].
bool isValidProCheckoutResult(PaymentInitiateResult result) {
  if (!isValidCheckoutRedirectUrl(result.redirectUrl)) return false;
  if (result.orderId.trim().isEmpty) return false;
  if (!(result.amount > 0) || !result.amount.isFinite) return false;
  if (result.currency.trim().isEmpty) return false;
  return true;
}

/// Validates initiate payload before opening [PaymentCheckoutScreen].
bool isValidExtraMenusCheckoutResult(ExtraMenusPurchaseResult result) {
  if (!isValidCheckoutRedirectUrl(result.redirectUrl)) return false;
  if (result.orderId.trim().isEmpty) return false;
  if (!(result.amount > 0) || !result.amount.isFinite) return false;
  if (result.quantity < 1) return false;
  if (!(result.pricePerMenu > 0) || !result.pricePerMenu.isFinite) return false;
  if (result.currency.trim().isEmpty) return false;
  return true;
}
