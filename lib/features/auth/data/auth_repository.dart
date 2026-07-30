import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../shared/models/auth_user.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/api_error_utils.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/auth/google_auth_service.dart';
import '../../../core/auth/owner_auth_method.dart';
import '../../../config/env.dart';

/// Outcomes of a verification resend that the UI has to tell apart.
enum ResendVerificationResult { sent, alreadyVerified, notFound }

class AuthRepository {
  AuthRepository({
    required this._client,
    required this._tokenStorage,
    required this._googleAuth,
  });

  final OwnerApiClient _client;
  final TokenStorage _tokenStorage;
  final GoogleAuthService _googleAuth;

  Future<AuthSession> login({
    required String email,
    required String password,
    String? recaptchaToken,
  }) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
          if (recaptchaToken != null && recaptchaToken.isNotEmpty)
            'recaptchaToken': recaptchaToken,
        },
        skipAuth: true,
      );
      final session = await _finalizeAuthenticatedSession(
        response.data!,
        authMethod: OwnerAuthMethod.email,
      );
      return session;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Login failed');
    }
  }

  Future<AuthSession> loginWithGoogle({required String locale}) async {
    try {
      final credentials = await _googleAuth.signIn();
      final data = <String, dynamic>{'locale': locale};
      final accessToken = credentials.accessToken?.trim();
      final idToken = credentials.idToken?.trim();
      if (idToken != null && idToken.isNotEmpty) {
        data['token'] = idToken;
      } else if (accessToken != null && accessToken.isNotEmpty) {
        data['access_token'] = accessToken;
      } else {
        throw ApiException(message: 'Failed to get Google credentials');
      }

      // Native Google cleanup only for this request's failures — never for
      // cancelled Google UI, email/password errors, or later /me failures.
      late final Response<Map<String, dynamic>> response;
      try {
        response = await _client.post<Map<String, dynamic>>(
          '/owner/auth/google',
          data: data,
          skipAuth: true,
        );
      } on DioException catch (e) {
        await _cleanupGoogleNativeSessionAfterAuthGoogleFailure(e);
        _client.throwApi(e, fallback: 'Google sign-in failed');
      }

      return _finalizeAuthenticatedSession(
        response.data!,
        authMethod: OwnerAuthMethod.google,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Google sign-in failed');
    }
  }

  /// Client-ready Apple Sign-In → `POST /owner/auth/apple`.
  ///
  /// Gated by [kAppleSignInEnabled]. Requires gateway/Express support before
  /// enabling in production (see `ios/IOS_RELEASE_SETUP.md`).
  Future<AuthSession> loginWithApple({
    required String identityToken,
    required String locale,
    String? authorizationCode,
    String? fullName,
    String? email,
  }) async {
    if (!kAppleSignInEnabled) {
      throw ApiException(
        message: 'Sign in with Apple is not enabled for this build',
      );
    }
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/auth/apple',
        data: {
          'token': identityToken,
          'locale': locale,
          if (authorizationCode != null && authorizationCode.isNotEmpty)
            'authorizationCode': authorizationCode,
          if (fullName != null && fullName.trim().isNotEmpty)
            'fullName': fullName.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        },
        skipAuth: true,
      );
      return _finalizeAuthenticatedSession(
        response.data!,
        authMethod: OwnerAuthMethod.apple,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Apple sign-in failed');
    }
  }

  /// Invalid Google token → signOut + disconnect.
  /// Other `/owner/auth/google` failures → signOut only (no revoke).
  /// Network/timeout without a response → no native Google cleanup.
  Future<void> _cleanupGoogleNativeSessionAfterAuthGoogleFailure(
    DioException e,
  ) async {
    if (e.response == null) return;

    if (_isInvalidGoogleTokenResponse(e)) {
      if (kDebugMode) {
        debugPrint(
          '[GoogleAuthDev] invalid Google token response — revoke path',
        );
      }
      await _googleAuth.revokeNativeSessionAfterInvalidGoogleToken();
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '[GoogleAuthDev] /owner/auth/google failed '
        '(status=${e.response?.statusCode}) — soft signOut only',
      );
    }
    await _googleAuth.clearNativeSessionAfterAuthFailure();
  }

  /// Matches Express `ApiErrors.invalidGoogleToken` (en/ar).
  ///
  /// Detection is intentionally loose: gateway/Nest may nest fields, and
  /// requiring exactly HTTP 400 previously skipped the disconnect path.
  static bool _isInvalidGoogleTokenResponse(DioException e) {
    final status = e.response?.statusCode;
    final texts = _collectErrorTexts(e.response?.data);

    for (final text in texts) {
      final normalized = text.trim().toLowerCase();
      if (normalized.contains('invalid google token')) {
        return true;
      }
      // Arabic: "رمز Google غير صالح" (tolerate casing / spacing)
      if (normalized.contains('رمز') &&
          normalized.contains('google') &&
          normalized.contains('صالح')) {
        return true;
      }
    }

    // Express always uses 400 for this error; keep as secondary signal when
    // the body only exposes a short localized `error` we already scanned.
    if (status == 400) {
      for (final text in texts) {
        final normalized = text.trim().toLowerCase();
        if (normalized.contains('google') &&
            (normalized.contains('token') ||
                normalized.contains('رمز') ||
                normalized.contains('invalid'))) {
          return true;
        }
      }
    }
    return false;
  }

  static List<String> _collectErrorTexts(dynamic data) {
    final texts = <String>[];
    void walk(dynamic value) {
      if (value == null) return;
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.isNotEmpty) texts.add(trimmed);
        return;
      }
      if (value is Map) {
        for (final entry in value.entries) {
          final key = entry.key.toString().toLowerCase();
          if (key.contains('error') ||
              key == 'message' ||
              key == 'detail' ||
              key == 'description') {
            walk(entry.value);
          }
        }
        // Nest often nests the Express payload under `message`.
        walk(value['message']);
        return;
      }
      if (value is List) {
        for (final item in value) {
          walk(item);
        }
      }
    }

    walk(data);
    return texts;
  }

  Future<void> signup({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
    String? restaurantName,
    required String locale,
    String? recaptchaToken,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/auth/signup',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'phoneNumber': phoneNumber.trim(),
          if (restaurantName != null && restaurantName.trim().isNotEmpty)
            'restaurantName': restaurantName.trim(),
          'locale': locale,
          if (recaptchaToken != null && recaptchaToken.isNotEmpty)
            'recaptchaToken': recaptchaToken,
        },
        skipAuth: true,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Signup failed');
    }
  }

  Future<AuthSession> signupAndLogin({
    required String name,
    required String email,
    required String password,
    required String phoneNumber,
    String? restaurantName,
    required String locale,
    String? recaptchaToken,
  }) async {
    await signup(
      name: name,
      email: email,
      password: password,
      phoneNumber: phoneNumber,
      restaurantName: restaurantName,
      locale: locale,
      recaptchaToken: recaptchaToken,
    );
    return login(
      email: email,
      password: password,
      recaptchaToken: recaptchaToken,
    );
  }

  Future<bool> checkEmailAvailable(String email) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/auth/check-availability',
        queryParameters: {'email': email.trim()},
        skipAuth: true,
      );
      return response.data?['isAvailable'] == true;
    } on DioException {
      return false;
    }
  }

  Future<bool> checkPhoneAvailable(String phoneNumber) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/auth/check-availability',
        queryParameters: {'phoneNumber': phoneNumber.trim()},
        skipAuth: true,
      );
      return response.data?['isAvailable'] == true;
    } on DioException {
      return false;
    }
  }

  Future<void> forgotPassword({
    required String email,
    required String locale,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/auth/forgot-password',
        data: {'email': email.trim(), 'locale': locale},
        skipAuth: true,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to send reset link');
    }
  }

  Future<void> resetPassword({
    required String token,
    required String newPassword,
    required String locale,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/auth/reset-password',
        data: {
          'token': token,
          'newPassword': newPassword,
          'locale': locale,
        },
        skipAuth: true,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to reset password');
    }
  }

  /// Asks for a new verification email.
  ///
  /// The link in that email opens the **web** app, so there is no in-app token
  /// entry to follow. The two expected refusals are meaningful rather than
  /// failures, so they come back as outcomes instead of exceptions.
  Future<ResendVerificationResult> resendVerification({
    required String email,
    required String locale,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/auth/resend-verification',
        data: {'email': email.trim(), 'locale': locale},
        skipAuth: true,
      );
      return ResendVerificationResult.sent;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400) return ResendVerificationResult.alreadyVerified;
      if (status == 404) return ResendVerificationResult.notFound;
      _client.throwApi(e, fallback: 'Failed to send the verification email');
    }
  }

  Future<AuthUser> fetchMe() async {
    try {
      final response = await _client.get<Map<String, dynamic>>('/owner/auth/me');
      final userJson = response.data?['user'];
      if (userJson is! Map) {
        throw ApiException(message: 'Invalid user response');
      }
      final map = Map<String, dynamic>.from(userJson);
      final user = AuthUser.fromJson(map);
      await _tokenStorage.saveCachedUserJson(user.toJson());
      return user;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load session');
    }
  }

  Future<AuthSession?> restoreSession() async {
    final refresh = await _tokenStorage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return null;
    final access = await _tokenStorage.getAccessToken();
    if (access == null || access.isEmpty) return null;
    final authMethod =
        await _tokenStorage.readAuthMethod() ?? OwnerAuthMethod.email;

    try {
      final user = await fetchMe();
      if (user.role != 'user') {
        await _tokenStorage.clear();
        return null;
      }
      return AuthSession(
        user: user,
        accessToken: access,
        refreshToken: refresh,
        authMethod: authMethod,
      );
    } catch (e) {
      // Authoritative auth failure → clear session.
      if (isAuthoritativeAuthFailure(e)) {
        await _tokenStorage.clear();
        return null;
      }
      // Transport / offline: keep tokens and restore last known user.
      final cached = await _tokenStorage.readCachedUserJson();
      if (cached != null) {
        final user = AuthUser.fromJson(cached);
        if (user.role == 'user' && user.id > 0) {
          return AuthSession(
            user: user,
            accessToken: access,
            refreshToken: refresh,
            authMethod: authMethod,
          );
        }
      }
      // Tokens exist but no cache and network failed — rethrow for bootstrap
      // to keep tokens without forcing login wipe when possible.
      rethrow;
    }
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    try {
      if (refreshToken != null) {
        await _client.post<Map<String, dynamic>>(
          '/owner/auth/logout',
          data: {'refreshToken': refreshToken},
          options: Options(extra: const {'skipSessionRecovery': true}),
        );
      }
    } catch (_) {
      // Match web: clear local session even if API fails.
    } finally {
      await _tokenStorage.clear();
      await _googleAuth.signOut();
    }
  }

  Future<AuthUser> updateProfile(Map<String, String> payload) async {
    try {
      final response = await _client.put<Map<String, dynamic>>(
        '/owner/user/profile',
        data: payload,
      );
      final userJson = response.data?['user'];
      if (userJson is Map<String, dynamic>) {
        return AuthUser.fromJson(userJson);
      }
      return fetchMe();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update profile');
    }
  }

  /// POST `/owner/user/change-password` — web account security settings.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/user/change-password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to change password');
    }
  }

  /// DELETE `/owner/user/account` — irreversible account deletion.
  ///
  /// Password accounts: `{ "password": "..." }` (current contract).
  /// Google accounts: `{ "provider": "google", "token": "<Google ID token>" }`
  /// after a fresh native Google re-auth. Express/gateway must accept this
  /// body for Google-only users (`Users.password` is NULL) — see
  /// `ios/IOS_RELEASE_SETUP.md`.
  Future<void> deleteAccount({
    String? password,
    String? googleIdToken,
  }) async {
    final data = <String, dynamic>{};
    final trimmedPassword = password?.trim();
    final trimmedGoogle = googleIdToken?.trim();
    if (trimmedPassword != null && trimmedPassword.isNotEmpty) {
      data['password'] = trimmedPassword;
    } else if (trimmedGoogle != null && trimmedGoogle.isNotEmpty) {
      data['provider'] = 'google';
      data['token'] = trimmedGoogle;
    } else {
      throw ApiException(
        message: 'Account deletion requires a password or Google confirmation',
      );
    }

    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/user/account',
        data: data,
      );
      await _tokenStorage.clear();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete account');
    }
  }

  Future<AuthSession> _finalizeAuthenticatedSession(
    Map<String, dynamic> data, {
    required OwnerAuthMethod authMethod,
  }) async {
    final session = _sessionFromAuthResponse(data, authMethod: authMethod);
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveAuthMethod(authMethod);
    final user = await fetchMe();
    return session.copyWith(user: user);
  }

  AuthSession _sessionFromAuthResponse(
    Map<String, dynamic> data, {
    OwnerAuthMethod authMethod = OwnerAuthMethod.email,
  }) {
    final userJson = data['user'];
    if (userJson is! Map<String, dynamic>) {
      throw ApiException(message: 'Invalid login response');
    }
    final user = AuthUser.fromJson(userJson);
    if (user.role != 'user') {
      throw ApiException(message: 'Owner app supports restaurant owners only');
    }
    final accessToken = data['accessToken']?.toString();
    final refreshToken = data['refreshToken']?.toString();
    if (accessToken == null || refreshToken == null) {
      throw ApiException(message: 'Missing tokens');
    }
    return AuthSession(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
      authMethod: authMethod,
    );
  }

  Future<void> persistSession(AuthSession session) async {
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStorage.saveAuthMethod(session.authMethod);
  }
}
