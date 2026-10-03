import 'package:flutter/foundation.dart';

/// Production API — direct backend (`api.ensmenu.com`).
/// Routes are mounted under `/api/...`.
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.ensmenu.com',
);

/// EasyKash browser return URL (Express `/api/payment/redirect`).
String get kMobilePaymentRedirectUrl =>
    '${kApiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/payment/redirect';

/// Public host for uploaded images (must match backend asset host).
const String kAssetPublicBaseUrl = String.fromEnvironment(
  'ASSET_PUBLIC_BASE_URL',
  defaultValue: 'https://api.ensmenu.com',
);

/// Express Socket.IO server for live order activity.
/// Override: `--dart-define=SOCKET_BASE_URL=https://api.ensmenu.com`
const String kSocketBaseUrl = String.fromEnvironment(
  'SOCKET_BASE_URL',
  defaultValue: 'https://api.ensmenu.com',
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

/// iOS OAuth client ID (Google Cloud iOS client for `com.ensmenu.ensOwnerApp`).
/// Required on iOS via: `--dart-define=GOOGLE_IOS_CLIENT_ID=...apps.googleusercontent.com`
/// Also set matching `GOOGLE_IOS_CLIENT_ID` / `GOOGLE_IOS_REVERSED_CLIENT_ID` in xcconfig.
const String kGoogleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

bool get kGoogleSignInEnabled => kGoogleWebClientId.trim().isNotEmpty;

/// Sign in with Apple is client-ready but gated off until the backend exposes
/// `POST /api/auth/apple` and this define is set for production builds.
const bool kAppleSignInEnabled = bool.fromEnvironment(
  'APPLE_SIGN_IN_ENABLED',
  defaultValue: false,
);

/// Android Maps SDK key for native map tiles only (not Places/Geocoding).
/// Required via: --dart-define=GOOGLE_MAPS_ANDROID_API_KEY=...
/// Native build also reads `GOOGLE_MAPS_ANDROID_API_KEY` from
/// `android/local.properties` or the environment for AndroidManifest.
const String kGoogleMapsAndroidApiKey = String.fromEnvironment(
  'GOOGLE_MAPS_ANDROID_API_KEY',
);

/// iOS Maps SDK key for native map tiles only (not Places/Geocoding).
/// Required via: --dart-define=GOOGLE_MAPS_IOS_API_KEY=...
/// Native build also reads `GOOGLE_MAPS_IOS_API_KEY` from xcconfig / Info.plist.
const String kGoogleMapsIosApiKey = String.fromEnvironment(
  'GOOGLE_MAPS_IOS_API_KEY',
);

/// True when the current platform has a Maps SDK key in build configuration.
bool get kGoogleMapsSdkEnabled {
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return kGoogleMapsAndroidApiKey.trim().isNotEmpty;
    case TargetPlatform.iOS:
      return kGoogleMapsIosApiKey.trim().isNotEmpty;
    default:
      return false;
  }
}

/// Alias for map UI gates (Maps SDK rendering only — Places use the backend).
bool get kGoogleMapsEnabled => kGoogleMapsSdkEnabled;

/// Default branch map center (Cairo area) — matches web BranchLocationPicker.
const double kDefaultBranchLatitude = 29.9602;
const double kDefaultBranchLongitude = 31.2569;
