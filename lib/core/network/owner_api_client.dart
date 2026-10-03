import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../storage/locale_storage.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'api_error_utils.dart';
import 'dio_network_messages.dart';

typedef TokenUpdateCallback =
    Future<void> Function(String accessToken, String refreshToken);

typedef LogoutCallback = Future<void> Function({bool sessionExpired});

class OwnerApiClient {
  OwnerApiClient({
    required this._tokenStorage,
    required this._localeStorage,
    required this.onTokensUpdated,
    required this.onLogout,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: kApiBaseUrl,
               connectTimeout: const Duration(seconds: 30),
               receiveTimeout: const Duration(seconds: 30),
               headers: const {'Content-Type': 'application/json'},
             ),
           ) {
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onError: _onError),
    );
  }

  final TokenStorage _tokenStorage;
  final LocaleStorage _localeStorage;
  final TokenUpdateCallback onTokensUpdated;
  final LogoutCallback onLogout;
  final Dio _dio;

  /// Shared refresh future. Cleared only when [_refreshConsumers] hits 0
  /// (after all waiters finish refresh + their single retry).
  Future<void>? _refreshFuture;
  int _refreshConsumers = 0;

  /// Monotonic generation so older refresh responses cannot overwrite newer tokens.
  int _tokenGeneration = 0;

  bool _logoutInProgress = false;
  bool _sessionRejectInFlight = false;

  bool get isLogoutInProgress => _logoutInProgress;

  void setLogoutInProgress(bool value) {
    _logoutInProgress = value;
  }

  /// Notification and other auxiliary APIs must not invalidate the session.
  bool _shouldBypassSessionRecovery(RequestOptions options) {
    if (_logoutInProgress) return true;
    if (options.extra['skipSessionRecovery'] == true) return true;
    return isAuxiliaryApiPath(options.path);
  }

  /// Paths where a 401/403 must not trigger refresh/logout flows.
  static bool isAuxiliaryApiPath(String path) {
    return path.contains('/owner/notifications/') ||
        path.contains('/notifications/') ||
        path.contains('/user/fcm-token') ||
        path.contains('/user/notifications');
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Normalize legacy /owner/* paths to direct backend /api/*
    if (options.path.startsWith('/owner/')) {
      options.path = options.path.replaceFirst('/owner/', '/api/');
    }

    final locale = await _localeStorage.readLocale();
    options.headers['Accept-Language'] = locale;

    final skipAuth = options.extra['skipAuth'] == true;
    if (!skipAuth) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    if (_shouldBypassSessionRecovery(requestOptions)) {
      handler.next(err);
      return;
    }

    final isRefreshPath = requestOptions.path.contains('/owner/auth/refresh') ||
        requestOptions.path.contains('/api/auth/refresh') ||
        requestOptions.path.endsWith('/auth/refresh');
    final alreadyRetried = requestOptions.extra['retried'] == true;
    final body = err.response?.data;
    final accessExpired = isAccessTokenExpiredDio(err);
    final authInvalid = responseBodyIndicatesAuthInvalidToken(body);
    final authMisconfigured = responseBodyIndicatesAuthMisconfigured(body);

    // After one post-refresh retry: never refresh again for this request cycle.
    if (alreadyRetried) {
      if (authInvalid || authMisconfigured) {
        // New access token rejected by backend — surface config/auth error.
        // Do not treat as session expiry and do not start another refresh.
        handler.next(err);
        return;
      }
      if (accessExpired) {
        // Still looks expired after a successful refresh + retry — stop.
        // Do not clear the session (may be a transient backend issue).
        handler.next(err);
        return;
      }
      handler.next(err);
      return;
    }

    // Genuine access-token expiry only → single shared refresh, then one retry.
    // Consumer count stays until this request finishes its retry so a second
    // refresh wave cannot rotate the same refresh token mid-retry.
    if (accessExpired && !isRefreshPath) {
      _refreshConsumers++;
      try {
        _refreshFuture ??= _doRefresh();
        await _refreshFuture!;
        final retryOptions = requestOptions.copyWith(
          extra: {...requestOptions.extra, 'retried': true},
        );
        final retryResponse = await _dio.fetch(retryOptions);
        handler.resolve(retryResponse);
        return;
      } catch (refreshError) {
        if (isAuthoritativeAuthFailure(refreshError)) {
          await _rejectSessionExpired(handler, err);
        } else {
          // Transport / HTTP 500 / non-authoritative refresh failure — keep tokens.
          handler.next(err);
        }
        return;
      } finally {
        _refreshConsumers--;
        if (_refreshConsumers <= 0) {
          _refreshConsumers = 0;
          _refreshFuture = null;
        }
      }
    }

    // Refresh endpoint: logout only on confirmed invalid/revoked refresh token.
    if (isRefreshPath && isAuthoritativeAuthFailure(err)) {
      await _rejectSessionExpired(handler, err);
      return;
    }

    handler.next(err);
  }

  Future<void> _rejectSessionExpired(
    ErrorInterceptorHandler handler,
    DioException err,
  ) async {
    if (!_sessionRejectInFlight) {
      _sessionRejectInFlight = true;
      try {
        await onLogout(sessionExpired: true);
      } finally {
        _sessionRejectInFlight = false;
      }
    }
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: DioExceptionType.badResponse,
        error: const SessionExpiredException(),
      ),
    );
  }

  Future<void> _doRefresh() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw ApiException(message: 'No refresh token');
    }

    final locale = await _localeStorage.readLocale();
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/refresh',
      data: {'refreshToken': refreshToken},
      options: Options(
        extra: const {'skipAuth': true},
        headers: {'Accept-Language': locale},
      ),
    );

    final data = response.data;
    final accessToken = data?['accessToken']?.toString();
    final newRefresh = data?['refreshToken']?.toString();
    if (accessToken == null ||
        accessToken.isEmpty ||
        newRefresh == null ||
        newRefresh.isEmpty) {
      throw ApiException(message: 'Invalid refresh response');
    }

    await _persistRefreshedTokens(
      accessToken: accessToken,
      refreshToken: newRefresh,
    );
  }

  /// Store access + refresh as one coordinated write; ignore stale generations.
  Future<void> _persistRefreshedTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final generation = ++_tokenGeneration;
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    if (generation != _tokenGeneration) {
      // A newer refresh completed while this write was in flight.
      return;
    }
    await onTokensUpdated(accessToken, refreshToken);
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
    Options? options,
  }) {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: (options ?? Options()).copyWith(
        extra: {...?options?.extra, 'skipAuth': skipAuth},
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    bool skipAuth = false,
    Options? options,
  }) {
    return _dio.post<T>(
      path,
      data: data,
      options: (options ?? Options()).copyWith(
        extra: {...?options?.extra, 'skipAuth': skipAuth},
      ),
    );
  }

  Future<Response<T>> put<T>(String path, {dynamic data}) {
    return _dio.put<T>(path, data: data);
  }

  Future<Response<T>> patch<T>(String path, {dynamic data}) {
    return _dio.patch<T>(path, data: data);
  }

  Future<Response<T>> delete<T>(String path, {dynamic data}) {
    return _dio.delete<T>(path, data: data);
  }

  Future<Response<T>> postMultipart<T>(
    String path, {
    required FormData formData,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) {
    return _dio.post<T>(
      path,
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        sendTimeout: sendTimeout ?? const Duration(seconds: 30),
        receiveTimeout: receiveTimeout ?? const Duration(seconds: 90),
      ),
    );
  }

  Never throwApi(
    DioException e, {
    String fallback = 'Request failed',
    String? locale,
  }) {
    if (e.error is SessionExpiredException) {
      final resolvedLocale =
          locale ??
          e.requestOptions.headers['Accept-Language']?.toString() ??
          'en';
      throw ApiException(
        message: (e.error! as SessionExpiredException).messageFor(
          resolvedLocale,
        ),
        statusCode: 401,
        errorType: 'session_expired',
      );
    }

    if (e.response == null) {
      throw ApiException(
        message: DioNetworkMessages.userMessage(e, fallback: fallback),
        statusCode: null,
        errorType: e.type.name,
      );
    }

    final data = e.response?.data;
    final resolvedLocale =
        locale ?? e.requestOptions.headers['Accept-Language']?.toString();

    if (responseBodyIndicatesAuthMisconfigured(data)) {
      throw ApiException.fromResponse(
        data,
        statusCode: e.response?.statusCode,
        fallback: 'Authentication service misconfigured',
        locale: resolvedLocale,
      );
    }

    if (responseBodyIndicatesAuthInvalidToken(data) &&
        !responseBodyIndicatesAccessTokenExpired(data)) {
      throw ApiException.fromResponse(
        data,
        statusCode: e.response?.statusCode,
        fallback: 'Invalid or expired token',
        locale: resolvedLocale,
      );
    }

    if (e.response?.statusCode == 403 &&
        responseBodyIndicatesCapabilityDenied(data)) {
      // Plan gate, not an auth failure: normalize the type so screens can
      // render their locked state. Never triggers refresh or logout.
      final mapped = ApiException.fromResponse(
        data,
        statusCode: 403,
        fallback: fallback,
        locale: resolvedLocale,
      );
      throw ApiException(
        message: mapped.message,
        statusCode: 403,
        errorType: 'capability_denied',
        details: mapped.details,
      );
    }

    if (isAccessTokenExpiredDio(e) ||
        responseBodyIndicatesAccessTokenExpired(data)) {
      // Access-token expiry alone is not an authoritative session death.
      // Session clear happens only via SessionExpiredException after confirmed
      // refresh-token rejection.
      throw ApiException(
        message: SessionExpiredException().messageFor(resolvedLocale ?? 'en'),
        statusCode: e.response?.statusCode ?? 401,
        errorType: 'token_expired',
      );
    }

    throw ApiException.fromResponse(
      data,
      statusCode: e.response?.statusCode,
      fallback: fallback,
      locale: resolvedLocale,
    );
  }
}

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final localeStorageProvider = Provider<LocaleStorage>((ref) => LocaleStorage());

final localeProvider = NotifierProvider<LocaleNotifier, String>(
  LocaleNotifier.new,
);

class LocaleNotifier extends Notifier<String> {
  @override
  String build() => 'ar';

  Future<void> load() async {
    state = await ref.read(localeStorageProvider).readLocale();
  }

  Future<void> setLocale(String locale) async {
    if (locale != 'ar' && locale != 'en') return;
    state = locale;
    await ref.read(localeStorageProvider).writeLocale(locale);
  }
}

final apiClientProvider = Provider<OwnerApiClient>((ref) {
  throw UnimplementedError('apiClientProvider must be overridden in main');
});
