import '../l10n/app_strings.dart';

/// Maps raw Google Sign-In / Credential Manager SDK text to user-facing copy.
String googleSignInUserMessage(String locale, {String? raw}) {
  final s = AppStrings(locale);
  final text = raw?.trim() ?? '';
  if (text.isEmpty) {
    return s.t('loginWithGoogleFailed');
  }

  final lower = text.toLowerCase();

  if (_matchesPlayServicesSetup(lower)) {
    return s.t('googleSignInUpdatePlayServicesMessage');
  }

  if (_matchesOAuthOrAppConfig(lower)) {
    return s.t('googleSignInConfigMessage');
  }

  if (_looksTechnical(lower)) {
    return s.t('loginWithGoogleFailed');
  }

  return text;
}

bool _matchesPlayServicesSetup(String lower) {
  return lower.contains('no provider dependencies') ||
      lower.contains('provider dependencies') ||
      lower.contains('getcredentialasync') ||
      lower.contains('credential provider') ||
      lower.contains('provider configuration');
}

bool _matchesOAuthOrAppConfig(String lower) {
  return lower.contains('account reauth failed') ||
      lower.contains('reauth failed') ||
      lower.contains('sha-1') ||
      lower.contains('serverclientid') ||
      lower.contains('oauth') ||
      lower.contains('client configuration') ||
      lower.contains('did not return a sign-in token') ||
      lower.contains('register android oauth') ||
      lower.contains('google_web_client_id') ||
      lower.contains('[16]') ||
      lower.contains('developer_error') ||
      lower.contains('10:');
}

bool _looksTechnical(String lower) {
  return lower.contains('exception') ||
      lower.contains('getcredential') ||
      lower.contains('credentialmanager') ||
      lower.contains('androidx.credentials') ||
      lower.contains('kotlin') ||
      lower.contains('java.lang') ||
      lower.contains('stacktrace') ||
      lower.contains('provider dependencies');
}
