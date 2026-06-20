import 'package:google_sign_in/google_sign_in.dart';

import '../../config/env.dart';
import '../network/api_exception.dart';
import 'google_play_services_checker.dart';

/// Credentials returned from Google Sign-In for backend `/owner/auth/google`.
class GoogleAuthCredentials {
  const GoogleAuthCredentials({
    this.accessToken,
    this.idToken,
  });

  final String? accessToken;
  final String? idToken;

  bool get isEmpty =>
      (accessToken == null || accessToken!.trim().isEmpty) &&
      (idToken == null || idToken!.trim().isEmpty);
}

class GoogleAuthService {
  static const _scopes = ['email', 'profile'];

  Future<void>? _initFuture;

  Future<void> _ensureInitialized() async {
    if (!kGoogleSignInEnabled) return;
    _initFuture ??= GoogleSignIn.instance.initialize(
      serverClientId: kGoogleWebClientId,
    );
    await _initFuture;
  }

  Future<GoogleAuthCredentials> signIn() async {
    if (!kGoogleSignInEnabled) {
      throw ApiException(
        message:
            'Google Sign-In is not configured (GOOGLE_WEB_CLIENT_ID is missing)',
      );
    }
    await _ensureInitialized();

    final playServices = await GooglePlayServicesChecker().check();
    if (!playServices.isReady) {
      throw GooglePlayServicesNotAvailable(playServices.issue!);
    }

    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: _scopes,
      );

      final idToken = account.authentication.idToken?.trim();
      final accessToken = await _resolveAccessToken(account);

      final credentials = GoogleAuthCredentials(
        accessToken: accessToken,
        idToken: idToken,
      );

      if (credentials.isEmpty) {
        throw ApiException(
          message: idToken == null || idToken.isEmpty
              ? 'Google did not return a sign-in token. '
                  'Verify OAuth web client ID and Android SHA-1 in Google Cloud.'
              : 'Failed to get Google credentials',
        );
      }

      return credentials;
    } on GoogleSignInException catch (e) {
      throw ApiException(message: _googleSignInFailureMessage(e));
    }
  }

  Future<String?> _resolveAccessToken(GoogleSignInAccount account) async {
    try {
      final silent = await account.authorizationClient.authorizationForScopes(
        _scopes,
      );
      final token = silent?.accessToken.trim();
      if (token != null && token.isNotEmpty) {
        return token;
      }
    } catch (_) {}

    try {
      final prompted = await account.authorizationClient.authorizeScopes(_scopes);
      final token = prompted.accessToken.trim();
      if (token.isNotEmpty) {
        return token;
      }
    } catch (_) {}

    return null;
  }

  String _googleSignInFailureMessage(GoogleSignInException e) {
    final detail = e.description?.trim();
    if (detail != null && detail.isNotEmpty) {
      return detail;
    }
    return 'Google sign-in failed (${e.code.name})';
  }

  Future<void> signOut() async {
    if (!kGoogleSignInEnabled) return;
    await _ensureInitialized();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Match web: local session clear must not depend on Google SDK.
    }
  }
}
