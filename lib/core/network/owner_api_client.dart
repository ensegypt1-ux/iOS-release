import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../storage/locale_storage.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'api_error_utils.dart';
import 'dio_network_debug.dart';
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

  Future<void>? _refreshFuture;
  bool _logoutInProgress = false;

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
    return path.contains('/owner/notifications/');
  }

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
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

    final isRefreshPath = requestOptions.path.contains('/owner/auth/refresh');
    final alreadyRetried = requestOptions.extra['retried'] == true;
    final tokenExpired = isSessionExpiredDio(err);

    if (tokenExpired && !alreadyRetried && !isRefreshPath) {
      try {
        await _refreshAccessToken();
        final retryOptions = requestOptions.copyWith(
          extra: {...requestOptions.extra, 'retried': true},
        );
        final retryResponse = await _dio.fetch(retryOptions);
        handler.resolve(retryResponse);
        return;
      } catch (_) {
        await _rejectSessionExpired(handler, err);
        return;
      }
    }

    if (tokenExpired) {
      await _rejectSessionExpired(handler, err);
      return;
    }

    handler.next(err);
  }

  Future<void> _rejectSessionExpired(
    ErrorInterceptorHandler handler,
    DioException err,
  ) async {
    await onLogout(sessionExpired: true);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: DioExceptionType.badResponse,
        error: const SessionExpiredException(),
      ),
    );
  }

  Future<void> _refreshAccessToken() {
    _refreshFuture ??= _doRefresh();
    return _refreshFuture!;
  }

  Future<void> _doRefresh() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        throw ApiException(message: 'No refresh token');
      }

      final locale = await _localeStorage.readLocale();
      final response = await _dio.post<Map<String, dynamic>>(
        '/owner/auth/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(
          extra: const {'skipAuth': true},
          headers: {'Accept-Language': locale},
        ),
      );

      final data = response.data;
      final accessToken = data?['accessToken']?.toString();
      final newRefresh = data?['refreshToken']?.toString();
      if (accessToken == null || newRefresh == null) {
        throw ApiException(message: 'Invalid refresh response');
      }

      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: newRefresh,
      );
      await onTokensUpdated(accessToken, newRefresh);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || isSessionExpiredDio(e)) {
        await onLogout(sessionExpired: true);
      }
      rethrow;
    } finally {
      _refreshFuture = null;
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool skipAuth = false,
  }) {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: Options(extra: {'skipAuth': skipAuth}),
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
          locale ?? e.requestOptions.headers['Accept-Language']?.toString() ?? 'en';
      throw ApiException(
        message: (e.error! as SessionExpiredException).messageFor(resolvedLocale),
        statusCode: 401,
        errorType: 'session_expired',
      );
    }

    if (e.response == null) {
      throw ApiException(
        message: DioNetworkDebug.userMessage(e, fallback: fallback),
        statusCode: null,
        errorType: e.type.name,
      );
    }

    final data = e.response?.data;
    final resolvedLocale =
        locale ?? e.requestOptions.headers['Accept-Language']?.toString();

    if (isSessionExpiredDio(e) ||
        responseBodyIndicatesTokenExpired(data)) {
      throw ApiException(
        message: SessionExpiredException().messageFor(resolvedLocale ?? 'en'),
        statusCode: e.response?.statusCode ?? 401,
        errorType: 'session_expired',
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
