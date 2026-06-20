/// Production API — mobile gateway (`mobapi.ensbot.net`), no `/api` prefix.
/// Gateway routes: `/owner/auth/...`, `/owner/menus/...`, etc.
/// Do not use `https://mobapi.ensbot.net/api` — that returns 404 Not Found.
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://mobapi.ensbot.net',
);

/// EasyKash browser return URL (gateway → Express `/payment/redirect`).
String get kMobilePaymentRedirectUrl =>
    '${kApiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/owner/payment/redirect';

/// Public host for uploaded images (must match gateway ASSET_PUBLIC_BASE_URL).
const String kAssetPublicBaseUrl = String.fromEnvironment(
  'ASSET_PUBLIC_BASE_URL',
  defaultValue: 'https://ensapi.ensbot.net',
);

/// Public menu subdomain suffix (matches web `NEXT_PUBLIC_MENU_URL` default).
const String kPublicMenuHostSuffix = String.fromEnvironment(
  'PUBLIC_MENU_HOST_SUFFIX',
  defaultValue: '.ensmenu.com',
);

const String kWhatsAppSupportUrl = 'https://wa.me/201500800050';

/// Public marketing site (legal pages: /privacy-policy, /terms-and-conditions).
const String kPublicWebBaseUrl = String.fromEnvironment(
  'PUBLIC_WEB_BASE_URL',
  defaultValue: 'https://ensmenu.com',
);

const String kPrivacyPolicyUrl = 'https://www.ensmenu.com/privacy-policy';
const String kTermsAndConditionsUrl =
    'https://www.ensmenu.com/terms-and-conditions';

/// Web reset-password page (opens in browser from mobile auth).
const String kWebResetPasswordUrl =
    'https://www.ensmenu.com/auth/reset-password';

/// ENS brand site linked from More footer.
const String kEnsBrandUrl = 'https://ens.eg';

/// Google OAuth Web client ID (same as backend GOOGLE_CLIENT_ID / web
/// NEXT_PUBLIC_GOOGLE_CLIENT_ID). Required for native Google Sign-In ID tokens.
/// Override via: --dart-define=GOOGLE_WEB_CLIENT_ID=xxx.apps.googleusercontent.com
const String kGoogleWebClientId = String.fromEnvironment(
  'GOOGLE_WEB_CLIENT_ID',
  defaultValue:
      '904800548270-a6hp1o11rfv9idnm6lb6eo7l68c4eqct.apps.googleusercontent.com',
);

bool get kGoogleSignInEnabled => kGoogleWebClientId.trim().isNotEmpty;
