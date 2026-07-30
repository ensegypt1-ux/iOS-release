import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../config/env.dart';
import '../network/api_exception.dart';

/// Credentials from native Sign in with Apple for `POST /owner/auth/apple`.
class AppleAuthCredentials {
  const AppleAuthCredentials({
    required this.identityToken,
    this.authorizationCode,
    this.email,
    this.givenName,
    this.familyName,
  });

  final String identityToken;
  final String? authorizationCode;
  final String? email;
  final String? givenName;
  final String? familyName;

  String? get fullName {
    final parts = <String>[
      if (givenName != null && givenName!.trim().isNotEmpty) givenName!.trim(),
      if (familyName != null && familyName!.trim().isNotEmpty)
        familyName!.trim(),
    ];
    if (parts.isEmpty) return null;
    return parts.join(' ');
  }
}

/// Native Sign in with Apple — used only when [kAppleSignInEnabled] is true.
class AppleAuthService {
  Future<bool> isAvailable() async {
    if (!kAppleSignInEnabled) return false;
    if (kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return false;
    }
    return SignInWithApple.isAvailable();
  }

  Future<AppleAuthCredentials> signIn() async {
    if (!kAppleSignInEnabled) {
      throw ApiException(
        message: 'Sign in with Apple is not enabled for this build',
      );
    }
    if (!await isAvailable()) {
      throw ApiException(
        message: 'Sign in with Apple is not available on this device',
      );
    }

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final identityToken = credential.identityToken?.trim();
    if (identityToken == null || identityToken.isEmpty) {
      throw ApiException(
        message: 'Apple did not return an identity token',
      );
    }

    return AppleAuthCredentials(
      identityToken: identityToken,
      authorizationCode: credential.authorizationCode,
      email: credential.email,
      givenName: credential.givenName,
      familyName: credential.familyName,
    );
  }
}
