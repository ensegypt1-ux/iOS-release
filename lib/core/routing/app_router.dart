import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_providers.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/profile_gate_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/suspended_gate_screen.dart';
import '../../features/categories/screens/categories_screen.dart';
import '../../features/categories/screens/category_form_screen.dart';
import '../../features/items/screens/item_form_screen.dart';
import '../../features/items/screens/items_screen.dart';
import '../../features/menus/screens/create_menu_screen.dart';
import '../../features/menus/screens/menu_design_screen.dart';
import '../../features/menus/screens/menu_import_screen.dart';
import '../../features/menus/screens/menu_action_center_screen.dart';
import '../../features/menus/screens/menu_media_screen.dart';
import '../../features/menus/screens/menu_delivery_settings_screen.dart';
import '../../features/menus/screens/menu_advertisements_screen.dart';
import '../../features/menus/screens/menu_hub_screen.dart';
import '../../features/menus/screens/menu_settings_screen.dart';
import '../../features/menus/screens/menu_analytics_screen.dart';
import '../../features/menus/screens/menu_activity_log_screen.dart';
import '../../features/menus/screens/menu_share_screen.dart';
import '../../features/menus/screens/menus_list_screen.dart';
import '../../features/profile/screens/menu_more_screen.dart';
import '../../features/menus/screens/account_staff_screen.dart';
import '../../features/menus/screens/account_staff_roles_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/orders/screens/account_orders_screen.dart';
import '../../features/menus/screens/menu_table_orders_screen.dart';
import '../../features/menus/screens/menu_online_orders_screen.dart';
import '../../features/menus/screens/menu_tables_screen.dart';
import '../../features/menus/screens/menu_display_order_screen.dart';
import '../../features/menus/screens/menu_ratings_screen.dart';
import '../../features/subscription/screens/subscription_screen.dart';
import '../../features/profile/screens/payment_history_screen.dart';
import '../../features/profile/screens/change_password_screen.dart';
import '../../features/profile/screens/delete_account_screen.dart';
import '../../shell/menu_owner_shell.dart';
import '../firebase/firebase_providers.dart';
import '../l10n/app_strings.dart';
import '../network/owner_api_client.dart';
import 'navigator_keys.dart' show rootNavigatorKey;

/// Notifies [GoRouter] when auth state changes so redirects re-run.
final routerRefreshListenableProvider = Provider<Listenable>((ref) {
  final notifier = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (previous, next) {
    if (previous?.status == next.status &&
        previous?.session == next.session &&
        previous?.isSuspended == next.isSuspended &&
        previous?.profileIncomplete == next.profileIncomplete) {
      return;
    }
    notifier.value++;
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

int? parseRouteInt(GoRouterState state, String key) {
  return int.tryParse(state.pathParameters[key] ?? '');
}

/// Returns a valid positive id or null when the path param is malformed.
int? requireRouteId(GoRouterState state, String key) {
  final value = parseRouteInt(state, key);
  if (value == null || value <= 0) return null;
  return value;
}

GoRoute _menuOverlayRoute({
  required String path,
  Widget Function(BuildContext context, GoRouterState state)? builder,
  Page<void> Function(BuildContext context, GoRouterState state)? pageBuilder,
}) {
  assert(builder != null || pageBuilder != null);
  return GoRoute(
    path: path,
    parentNavigatorKey: rootNavigatorKey,
    builder: builder,
    pageBuilder: pageBuilder,
  );
}

Widget _invalidMenuFallback(BuildContext context) {
  final locale = ProviderScope.containerOf(context).read(localeProvider);
  final s = AppStrings(locale);
  return Scaffold(
    appBar: AppBar(title: Text(s.t('notFoundTitle'))),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.t('notFoundMessage'), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/menus'),
              child: Text(s.t('backToMenus')),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _menuIdBuilder(
  BuildContext context,
  GoRouterState state,
  Widget Function(int menuId) build,
) {
  final menuId = requireRouteId(state, 'menuId');
  if (menuId == null) return _invalidMenuFallback(context);
  return build(menuId);
}

/// Fixed shell tab roots (no path params) — required by go_router for
/// [StatefulShellBranch] default locations.
String _shellTabRoot(MenuOwnerTab tab) => menuOwnerTabRoot(tab);

StatefulShellBranch _menuTabBranch({
  required MenuOwnerTab tab,
  required Widget Function(int menuId) screen,
}) {
  final root = _shellTabRoot(tab);
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: root,
        // Bare root without :menuId — never a real destination.
        redirect: (context, state) {
          if (state.uri.path == root) return '/menus';
          return null;
        },
        routes: [
          GoRoute(
            path: ':menuId',
            builder: (context, state) => _menuIdBuilder(context, state, screen),
          ),
        ],
      ),
    ],
  );
}

/// Preserves query strings when rewriting legacy `/menus/:id/...` tab URLs.
String _withQuery(GoRouterState state, String path) {
  final query = state.uri.query;
  if (query.isEmpty) return path;
  return '$path?$query';
}

GoRoute _legacyMenuTabRedirect({
  required String legacyPath,
  required String Function(int menuId) toLocation,
}) {
  return GoRoute(
    path: legacyPath,
    redirect: (context, state) {
      final menuId = requireRouteId(state, 'menuId');
      if (menuId == null) return '/menus';
      return _withQuery(state, toLocation(menuId));
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ref.watch(routerRefreshListenableProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refreshListenable,
    observers: [ref.read(firebaseAnalyticsServiceProvider).routeObserver],
    errorBuilder: (context, state) => _invalidMenuFallback(context),
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.uri.path;

      final bootstrapping = auth.status == AuthStatus.unknown;

      if (bootstrapping) {
        return path == '/' ? null : '/';
      }

      final isAuthRoute = path.startsWith('/auth');

      if (auth.status == AuthStatus.unauthenticated) {
        if (isAuthRoute) return null;
        return '/auth/login';
      }

      if (auth.isSuspended) {
        if (path == '/gates/suspended') return null;
        return '/gates/suspended';
      }

      if (auth.profileIncomplete) {
        if (path == '/gates/profile') return null;
        return '/gates/profile';
      }

      if (isAuthRoute || path == '/' || path.startsWith('/gates')) {
        return '/menus';
      }

      // Malformed menu id in path → menus list
      final menuMatch = RegExp(r'^/menus/([^/]+)').firstMatch(path);
      if (menuMatch != null) {
        final segment = menuMatch.group(1)!;
        const reserved = {
          'create',
          'home',
          'categories',
          'items',
          'import',
          'more',
        };
        if (!reserved.contains(segment)) {
          final id = int.tryParse(segment);
          if (id == null || id <= 0) return '/menus';
        }
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (context, state) =>
            ResetPasswordScreen(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/gates/suspended',
        builder: (context, state) => const SuspendedGateScreen(),
      ),
      GoRoute(
        path: '/gates/profile',
        builder: (context, state) => const ProfileGateScreen(),
      ),
      GoRoute(
        path: '/menus',
        builder: (context, state) => const MenusListScreen(),
      ),
      GoRoute(
        path: '/menus/create',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const CreateMenuScreen(),
      ),
      GoRoute(
        path: '/staff',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AccountStaffScreen(),
        routes: [
          GoRoute(
            path: 'roles',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const AccountStaffRolesScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/orders',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AccountOrdersScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final menuId = requireRouteId(state, 'menuId');
          if (menuId == null) {
            return _invalidMenuFallback(context);
          }
          return MenuOwnerShell(
            menuId: menuId,
            navigationShell: navigationShell,
          );
        },
        branches: [
          _menuTabBranch(
            tab: MenuOwnerTab.home,
            screen: (menuId) => MenuHubScreen(menuId: menuId),
          ),
          _menuTabBranch(
            tab: MenuOwnerTab.categories,
            screen: (menuId) => CategoriesScreen(menuId: menuId),
          ),
          _menuTabBranch(
            tab: MenuOwnerTab.items,
            screen: (menuId) => ItemsScreen(menuId: menuId),
          ),
          _menuTabBranch(
            tab: MenuOwnerTab.import,
            screen: (menuId) => MenuImportScreen(menuId: menuId),
          ),
          _menuTabBranch(
            tab: MenuOwnerTab.more,
            screen: (menuId) => MenuMoreScreen(menuId: menuId),
          ),
        ],
      ),
      // Full-screen overlays keep the classic /menus/:menuId/... URLs.
      _menuOverlayRoute(
        path: '/menus/:menuId/share',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuShareScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/analytics',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuAnalyticsScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/subscription',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => SubscriptionScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/payment-history',
        builder: (context, state) {
          final menuId = requireRouteId(state, 'menuId');
          if (menuId == null) return _invalidMenuFallback(context);
          return PaymentHistoryScreen(
            menuId: menuId,
            fallbackRoute: menuOwnerTabLocation(MenuOwnerTab.more, menuId),
          );
        },
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/activity',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuActivityLogScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/action-center',
        pageBuilder: (context, state) {
          final menuId = requireRouteId(state, 'menuId');
          final child = menuId == null
              ? _invalidMenuFallback(context)
              : MenuActionCenterScreen(menuId: menuId);
          return CustomTransitionPage<void>(
            key: state.pageKey,
            child: child,
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                    reverseCurve: Curves.easeInCubic,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.02),
                        end: Offset.zero,
                      ).animate(curved),
                      child: child,
                    ),
                  );
                },
          );
        },
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuSettingsScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings/design',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuDesignScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings/media',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuMediaScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings/delivery',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuDeliverySettingsScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/advertisements',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuAdvertisementsScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/tables',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuTablesScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/table-orders',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuTableOrdersScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/online-orders',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuOnlineOrdersScreen(menuId: menuId),
        ),
      ),
      // Staff is account-scoped since multi-menu grants: the legacy per-menu
      // deep links keep working by redirecting to the account screens.
      GoRoute(
        path: '/menus/:menuId/staff',
        redirect: (context, state) => _withQuery(state, '/staff'),
      ),
      GoRoute(
        path: '/menus/:menuId/staff/roles',
        redirect: (context, state) => _withQuery(state, '/staff/roles'),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/display-order',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuDisplayOrderScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/ratings',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => MenuRatingsScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/change-password',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => ChangePasswordScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/delete-account',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => DeleteAccountScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/categories/new',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => CategoryFormScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/categories/:categoryId/edit',
        builder: (context, state) {
          final menuId = requireRouteId(state, 'menuId');
          final categoryId = requireRouteId(state, 'categoryId');
          if (menuId == null || categoryId == null) {
            return _invalidMenuFallback(context);
          }
          return CategoryFormScreen(menuId: menuId, categoryId: categoryId);
        },
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/items/new',
        builder: (context, state) => _menuIdBuilder(
          context,
          state,
          (menuId) => ItemFormScreen(menuId: menuId),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/items/:itemId/edit',
        builder: (context, state) {
          final menuId = requireRouteId(state, 'menuId');
          final itemId = requireRouteId(state, 'itemId');
          if (menuId == null || itemId == null) {
            return _invalidMenuFallback(context);
          }
          return ItemFormScreen(menuId: menuId, itemId: itemId);
        },
      ),
      // Legacy deep links → fixed shell tab URLs (after overlays so nested
      // /categories/new and /items/new are not stolen).
      _legacyMenuTabRedirect(
        legacyPath: '/menus/:menuId/categories',
        toLocation: (id) => menuOwnerTabLocation(MenuOwnerTab.categories, id),
      ),
      _legacyMenuTabRedirect(
        legacyPath: '/menus/:menuId/items',
        toLocation: (id) => menuOwnerTabLocation(MenuOwnerTab.items, id),
      ),
      _legacyMenuTabRedirect(
        legacyPath: '/menus/:menuId/import',
        toLocation: (id) => menuOwnerTabLocation(MenuOwnerTab.import, id),
      ),
      _legacyMenuTabRedirect(
        legacyPath: '/menus/:menuId/more',
        toLocation: (id) => menuOwnerTabLocation(MenuOwnerTab.more, id),
      ),
      _legacyMenuTabRedirect(
        legacyPath: '/menus/:menuId',
        toLocation: (id) => menuOwnerTabLocation(MenuOwnerTab.home, id),
      ),
    ],
  );
});
