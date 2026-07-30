import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_messaging_providers.dart';
import '../../../core/firebase/firebase_analytics_service.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../../core/images/ens_image_cache_manager.dart';
import '../../../core/network/api_error_utils.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/realtime/owner_realtime_providers.dart';
import '../../../core/auth/google_auth_service.dart';
import '../../../core/auth/apple_auth_service.dart';
import '../../../core/routing/navigator_keys.dart';
import '../../../core/storage/menu_health_storage.dart';
import '../../../shared/models/auth_user.dart';
import '../../categories/data/categories_repository.dart';
import '../../items/data/items_repository.dart';
import '../../menus/data/ads_repository.dart';
import '../../menus/data/google_places_location_service.dart';
import '../../menus/data/menu_activity_recorder_provider.dart';
import '../../menus/data/menu_customization_repository.dart';
import '../../menus/data/menu_import_repository.dart';
import '../../menus/data/menus_repository.dart';
import '../../menus/menu_health/menu_health_provider.dart';
import '../../menus/providers/menus_list_providers.dart';
import '../../images/data/image_search_repository.dart';
import '../../upload/data/upload_repository.dart';
import '../../profile/data/delivery_settings_repository.dart';
import '../../subscription/providers/subscription_providers.dart';
import '../data/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    required this.status,
    this.session,
    this.isLoading = false,
    this.isLoggingOut = false,
    this.error,
    this.sessionExpired = false,
  });

  final AuthStatus status;
  final AuthSession? session;
  final bool isLoading;
  final bool isLoggingOut;
  final String? error;
  final bool sessionExpired;

  AuthUser? get user => session?.user;

  bool get isSuspended => user?.isSuspended == true;

  bool get profileIncomplete => user != null && !user!.profileComplete;

  /// First route after a successful owner login (matches [app_router] redirect).
  String get postLoginRoute {
    if (isSuspended) return '/gates/suspended';
    if (profileIncomplete) return '/gates/profile';
    return '/menus';
  }

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    bool? isLoading,
    bool? isLoggingOut,
    String? error,
    bool? sessionExpired,
    bool clearError = false,
    bool clearSession = false,
    bool clearSessionExpired = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      session: clearSession ? null : (session ?? this.session),
      isLoading: isLoading ?? this.isLoading,
      isLoggingOut: isLoggingOut ?? this.isLoggingOut,
      error: clearError ? null : (error ?? this.error),
      sessionExpired: clearSessionExpired
          ? false
          : (sessionExpired ?? this.sessionExpired),
    );
  }
}

final googleAuthServiceProvider = Provider<GoogleAuthService>((ref) {
  return GoogleAuthService();
});

final appleAuthServiceProvider = Provider<AppleAuthService>((ref) {
  return AppleAuthService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    client: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    googleAuth: ref.watch(googleAuthServiceProvider),
  );
});

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  bool _bootstrapStarted = false;
  bool _logoutInProgress = false;

  @override
  AuthState build() {
    Future.microtask(() => bootstrap());
    return const AuthState(status: AuthStatus.unknown, isLoading: true);
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  FirebaseAnalyticsService get _analytics =>
      ref.read(firebaseAnalyticsServiceProvider);

  Future<void> _bindAnalyticsUser(AuthUser user) =>
      _analytics.setUserId(user.id.toString());

  Future<void> _syncPushAfterAuth() async {
    if (state.status != AuthStatus.authenticated || state.session == null) {
      return;
    }
    unawaited(syncPushRegistrationForAuth(ref));
  }

  Future<void> _clearAnalyticsUser() async {
    await _analytics.logLogout();
    await _analytics.clearUserId();
  }

  void _applyAuthenticatedSession(AuthSession session) {
    state = AuthState(
      status: AuthStatus.authenticated,
      session: session,
      isLoading: false,
    );
  }

  void _runPostLoginSideEffects(AuthSession session, {required String method}) {
    unawaited(_analytics.logLogin(method: method).catchError((_) {}));
    unawaited(_bindAnalyticsUser(session.user).catchError((_) {}));
    _syncPushAfterAuth();
  }

  void _navigateAfterLogin() {
    void tryNavigate(int attempt) {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        GoRouter.of(context).go(state.postLoginRoute);
        return;
      }
      if (attempt >= 8) {
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        tryNavigate(attempt + 1);
      });
    }

    tryNavigate(0);
  }

  /// Restores session from secure storage + `/owner/auth/me`.
  /// Never leaves the app in [AuthStatus.unknown] — always resolves to
  /// authenticated or unauthenticated (login).
  /// Network failures with valid tokens keep the user signed in via cache.
  Future<void> bootstrap({bool force = false}) async {
    if (_bootstrapStarted && !force) return;
    _bootstrapStarted = true;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      status: AuthStatus.unknown,
    );

    try {
      await ref
          .read(localeProvider.notifier)
          .load()
          .timeout(const Duration(seconds: 5), onTimeout: () {});

      final session = await _repo.restoreSession().timeout(
        const Duration(seconds: 20),
      );

      if (session == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }

      state = AuthState(status: AuthStatus.authenticated, session: session);
      await _bindAnalyticsUser(session.user);
      _syncPushAfterAuth();
    } catch (e) {
      // Only wipe tokens on authoritative auth failure — not offline/timeout.
      if (isAuthoritativeAuthFailure(e)) {
        try {
          await _repo.logout();
        } catch (_) {}
        state = AuthState(
          status: AuthStatus.unauthenticated,
          error: e.toString(),
        );
      } else {
        // Transport failure without cached user: stay unauthenticated but
        // do not clear tokens so a later online bootstrap can succeed.
        state = AuthState(
          status: AuthStatus.unauthenticated,
          error: e.toString(),
        );
      }
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> login(
    String email,
    String password, {
    String? recaptchaToken,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _repo.login(
        email: email,
        password: password,
        recaptchaToken: recaptchaToken,
      );
      _applyAuthenticatedSession(session);
      _runPostLoginSideEffects(session, method: 'email');
      _navigateAfterLogin();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> loginWithGoogle() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final locale = ref.read(localeProvider);
      final session = await _repo.loginWithGoogle(locale: locale);
      _applyAuthenticatedSession(session);
      _runPostLoginSideEffects(session, method: 'google');
      _navigateAfterLogin();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> loginWithApple() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final locale = ref.read(localeProvider);
      final credentials = await ref.read(appleAuthServiceProvider).signIn();
      final session = await _repo.loginWithApple(
        identityToken: credentials.identityToken,
        locale: locale,
        authorizationCode: credentials.authorizationCode,
        fullName: credentials.fullName,
        email: credentials.email,
      );
      _applyAuthenticatedSession(session);
      _runPostLoginSideEffects(session, method: 'apple');
      _navigateAfterLogin();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> register({
    required String fullName,
    required String restaurantName,
    required String email,
    required String phone,
    required String password,
    required String locale,
    String? recaptchaToken,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _repo.signupAndLogin(
        name: fullName,
        email: email,
        password: password,
        phoneNumber: phone,
        restaurantName: restaurantName,
        locale: locale,
        recaptchaToken: recaptchaToken,
      );
      await _repo.persistSession(session);
      _applyAuthenticatedSession(session);
      _runPostLoginSideEffects(session, method: 'email');
      _navigateAfterLogin();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    final current = state.session;
    if (current == null) return;
    final user = await _repo.fetchMe();
    state = AuthState(
      status: AuthStatus.authenticated,
      session: AuthSession(
        user: user,
        accessToken: current.accessToken,
        refreshToken: current.refreshToken,
      ),
    );
  }

  Future<void> completeProfile({
    required String? phoneNumber,
    required String? restaurantName,
  }) async {
    final payload = <String, String>{};
    if (phoneNumber != null && phoneNumber.trim().isNotEmpty) {
      payload['phoneNumber'] = phoneNumber.trim();
    }
    if (restaurantName != null && restaurantName.trim().isNotEmpty) {
      payload['restaurantName'] = restaurantName.trim();
      payload['resturantName'] = restaurantName.trim();
    }
    if (payload.isEmpty) return;

    final user = await _repo.updateProfile(payload);
    final current = state.session!;
    state = AuthState(
      status: AuthStatus.authenticated,
      session: AuthSession(
        user: user,
        accessToken: current.accessToken,
        refreshToken: current.refreshToken,
      ),
    );
  }

  Future<void> logout({bool sessionExpired = false}) async {
    if (_logoutInProgress) return;
    _logoutInProgress = true;

    final wasAuthenticated = state.status == AuthStatus.authenticated;
    state = state.copyWith(isLoggingOut: true, clearError: true);

    ref.read(apiClientProvider).setLogoutInProgress(true);

    String? errorMessage;
    try {
      if (wasAuthenticated) {
        try {
          await unregisterPushForLogout(
            ref,
          ).timeout(const Duration(seconds: 10), onTimeout: () {});
        } catch (_) {}

        try {
          await _clearAnalyticsUser();
        } catch (_) {}
      }

      try {
        await _repo.logout();
      } catch (e) {
        errorMessage = e.toString();
        try {
          await ref.read(tokenStorageProvider).clear();
        } catch (_) {}
        try {
          await ref.read(googleAuthServiceProvider).signOut();
        } catch (_) {}
      }
    } finally {
      await _clearUserScopedAppState();
      ref.read(apiClientProvider).setLogoutInProgress(false);
      _logoutInProgress = false;
      state = AuthState(
        status: AuthStatus.unauthenticated,
        sessionExpired: sessionExpired,
        error: errorMessage,
        isLoggingOut: false,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToLogin();
      });
    }
  }

  /// Clears account-scoped caches/providers. Preserves locale and device id.
  Future<void> _clearUserScopedAppState() async {
    try {
      ref.read(ownerRealtimeControllerProvider).stop();
    } catch (_) {}

    try {
      ref.read(menusRepositoryProvider).clearAllCaches();
    } catch (_) {}

    try {
      clearMenuHealthCache();
    } catch (_) {}

    try {
      ref.read(menuCatalogRefreshProvider.notifier).reset();
    } catch (_) {}

    try {
      ref.read(menusListNoticeProvider.notifier).clear();
    } catch (_) {}

    try {
      ref.read(menuHealthRefreshProvider.notifier).bump();
    } catch (_) {}

    try {
      ref.invalidate(subscriptionPageDataProvider);
    } catch (_) {}

    try {
      ref.invalidate(menuHealthProvider);
    } catch (_) {}

    try {
      ref.invalidate(menuHealthStorageProvider);
    } catch (_) {}

    try {
      await ref.read(menuActivityLocalStoreProvider).clearAll();
    } catch (_) {}

    try {
      final health = await MenuHealthStorage.create();
      await health.clearAll();
    } catch (_) {}

    try {
      await EnsImageCacheManager.clear();
    } catch (_) {}
  }

  void _navigateToLogin() {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    GoRouter.of(context).go('/auth/login');
  }

  void clearSessionExpiredFlag() {
    if (!state.sessionExpired) return;
    state = state.copyWith(clearSessionExpired: true);
  }

  void updateTokens(String accessToken, String refreshToken) {
    final current = state.session;
    if (current == null) return;
    state = AuthState(
      status: AuthStatus.authenticated,
      session: AuthSession(
        user: current.user,
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
    );
  }
}

final menusRepositoryProvider = Provider<MenusRepository>((ref) {
  return MenusRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

final categoriesRepositoryProvider = Provider<CategoriesRepository>((ref) {
  return CategoriesRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

final itemsRepositoryProvider = Provider<ItemsRepository>((ref) {
  return ItemsRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  return UploadRepository(ref.watch(apiClientProvider));
});

final imageSearchRepositoryProvider = Provider<ImageSearchRepository>((ref) {
  return ImageSearchRepository(ref.watch(apiClientProvider));
});

final menuCustomizationRepositoryProvider =
    Provider<MenuCustomizationRepository>((ref) {
      return MenuCustomizationRepository(
        ref.watch(apiClientProvider),
        ref.watch(menuActivityRecorderProvider),
      );
    });

final adsRepositoryProvider = Provider<AdsRepository>((ref) {
  return AdsRepository(
    ref.watch(apiClientProvider),
    ref.watch(menuActivityRecorderProvider),
  );
});

final menuImportRepositoryProvider = Provider<MenuImportRepository>((ref) {
  return MenuImportRepository(ref.watch(apiClientProvider));
});

final deliverySettingsRepositoryProvider = Provider<DeliverySettingsRepository>(
  (ref) {
    return DeliverySettingsRepository(ref.watch(apiClientProvider));
  },
);

final googlePlacesLocationServiceProvider =
    Provider<GooglePlacesLocationService>((ref) {
  return GooglePlacesLocationService(ref.watch(apiClientProvider));
});

/// Bumped after catalog mutations (e.g. AI import save) so tab screens refetch.
final menuCatalogRefreshProvider =
    NotifierProvider<MenuCatalogRefreshRegistry, Map<int, int>>(
      MenuCatalogRefreshRegistry.new,
    );

class MenuCatalogRefreshRegistry extends Notifier<Map<int, int>> {
  @override
  Map<int, int> build() => {};

  void bump(int menuId) {
    ref.read(menusRepositoryProvider).invalidateMenuDetailCache(menuId);
    state = {...state, menuId: (state[menuId] ?? 0) + 1};
  }

  void reset() => state = {};

  int version(int menuId) => state[menuId] ?? 0;
}
