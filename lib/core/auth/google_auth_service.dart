import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import '../../config/env.dart';
import '../network/api_exception.dart';
import 'google_id_token_dev_diagnostics.dart';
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

  /// In-flight native credential cleanup. [signIn] awaits this so
  /// [authenticate] never races a stale Credential Manager session.
  Future<void>? _pendingNativeClear;

  /// iOS OAuth client ID when provided via dart-define; other platforms omit it.
  static String? get _iosClientId {
    if (defaultTargetPlatform != TargetPlatform.iOS) return null;
    final id = kGoogleIosClientId.trim();
    return id.isEmpty ? null : id;
  }

  Future<void> _ensureInitialized() async {
    if (!kGoogleSignInEnabled) return;
    // google_sign_in 7.2.0: high-level initialize exactly once (auth event wiring).
    _initFuture ??= GoogleSignIn.instance.initialize(
      clientId: _iosClientId,
      serverClientId: kGoogleWebClientId,
    );
    await _initFuture;
  }

  /// Updates the platform nonce without re-subscribing auth event streams.
  ///
  /// Credential Manager can return the same unexpired ID token after
  /// [signOut]/[clearCredentialState]. A new nonce forces a newly issued JWT.
  Future<void> _applyFreshNonce() async {
    if (!kGoogleSignInEnabled) return;
    final nonce = _generateNonce();
    await GoogleSignInPlatform.instance.init(
      InitParameters(
        clientId: _iosClientId,
        serverClientId: kGoogleWebClientId,
        nonce: nonce,
      ),
    );
    if (kDebugMode) {
      debugPrint('[GoogleAuthDev] applied fresh auth nonce for authenticate');
    }
  }

  static String _generateNonce([int length = 32]) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  Future<GoogleAuthCredentials> signIn() async {
    if (!kGoogleSignInEnabled) {
      throw ApiException(
        message:
            'Google Sign-In is not configured (GOOGLE_WEB_CLIENT_ID is missing)',
      );
    }
    await _ensureInitialized();

    // Retry must not call authenticate() until prior failure cleanup finishes.
    final pendingClear = _pendingNativeClear;
    if (pendingClear != null) {
      await pendingClear;
    }

    // Always rotate nonce so authenticate cannot reuse a cached ID token JWT.
    await _applyFreshNonce();

    final playServices = await GooglePlayServicesChecker().check();
    if (!playServices.isReady) {
      throw GooglePlayServicesNotAvailable(playServices.issue!);
    }

    try {
      // Always request a fresh authentication result — never reuse a prior account.
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: _scopes,
      );

      final idToken = account.authentication.idToken?.trim();
      final accessToken = await _resolveAccessToken(account);

      if (kDebugMode) {
        GoogleIdTokenDevDiagnostics.recordAttempt(idToken);
      }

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

  /// Clears the native Google session after a non-token `/owner/auth/google` failure.
  ///
  /// Uses [GoogleSignIn.signOut] only — does not revoke Google access.
  Future<void> clearNativeSessionAfterAuthFailure() async {
    await _runNativeClear(_signOutOnly);
  }

  /// Invalid Google token verification: [signOut] then [disconnect], both awaited.
  ///
  /// Does not touch ENSMENU tokens, prefs, or other app storage.
  Future<void> revokeNativeSessionAfterInvalidGoogleToken() async {
    await _runNativeClear(_signOutThenDisconnect);
  }

  Future<void> _runNativeClear(Future<void> Function() action) async {
    if (!kGoogleSignInEnabled) return;

    // Serialize cleanups so a soft signOut never skips a required disconnect.
    while (_pendingNativeClear != null) {
      await _pendingNativeClear;
    }

    final clearFuture = action();
    _pendingNativeClear = clearFuture;
    try {
      await clearFuture;
    } finally {
      if (identical(_pendingNativeClear, clearFuture)) {
        _pendingNativeClear = null;
      }
    }
  }

  Future<void> _signOutOnly() async {
    await _ensureInitialized();
    try {
      await GoogleSignIn.instance.signOut();
      if (kDebugMode) {
        debugPrint('[GoogleAuthDev] signOut completed (soft clear)');
      }
    } catch (_) {
      // Best-effort; callers must still finish the failed login state.
    }
  }

  Future<void> _signOutThenDisconnect() async {
    await _ensureInitialized();
    // Do not gate disconnect on signOut throwing — Credential Manager can
    // report a successful clear and still hand back a stale ID token.
    try {
      await GoogleSignIn.instance.signOut();
      if (kDebugMode) {
        debugPrint('[GoogleAuthDev] signOut completed (invalid-token path)');
      }
    } catch (_) {}
    try {
      // Revokes granted accounts in the Android plugin cache, then clears again.
      await GoogleSignIn.instance.disconnect();
      if (kDebugMode) {
        debugPrint('[GoogleAuthDev] disconnect completed (invalid-token path)');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GoogleAuthDev] disconnect failed: ${e.runtimeType}');
      }
    }
    // Prepare nonce for the next authenticate while still holding the clear lock.
    try {
      await _applyFreshNonce();
    } catch (_) {}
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

  /// Normal ENSMENU logout path — clears Google session without revoking access.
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
