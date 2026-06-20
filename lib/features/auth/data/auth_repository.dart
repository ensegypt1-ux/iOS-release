import 'package:dio/dio.dart';

import '../../../shared/models/auth_user.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/auth/google_auth_service.dart';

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
      final session = _sessionFromAuthResponse(response.data!);
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      final user = await fetchMe();
      return AuthSession(
        user: user,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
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

      final response = await _client.post<Map<String, dynamic>>(
        '/owner/auth/google',
        data: data,
        skipAuth: true,
      );
      final session = _sessionFromAuthResponse(response.data!);
      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      final user = await fetchMe();
      return AuthSession(
        user: user,
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Google sign-in failed');
    }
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

  Future<AuthUser> fetchMe() async {
    try {
      final response = await _client.get<Map<String, dynamic>>('/owner/auth/me');
      final userJson = response.data?['user'];
      if (userJson is! Map<String, dynamic>) {
        throw ApiException(message: 'Invalid user response');
      }
      return AuthUser.fromJson(userJson);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load session');
    }
  }

  Future<AuthSession?> restoreSession() async {
    final refresh = await _tokenStorage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return null;
    final access = await _tokenStorage.getAccessToken();
    if (access == null || access.isEmpty) return null;
    final user = await fetchMe();
    if (user.role != 'user') {
      await _tokenStorage.clear();
      return null;
    }
    return AuthSession(
      user: user,
      accessToken: access,
      refreshToken: refresh,
    );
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

  AuthSession _sessionFromAuthResponse(Map<String, dynamic> data) {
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
    );
  }

  Future<void> persistSession(AuthSession session) async {
    await _tokenStorage.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
  }
}
