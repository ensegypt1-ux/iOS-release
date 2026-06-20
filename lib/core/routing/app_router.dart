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
import '../../features/menus/screens/menu_advertisements_screen.dart';
import '../../features/menus/screens/menu_hub_screen.dart';
import '../../features/menus/screens/menu_settings_screen.dart';
import '../../features/menus/screens/menu_analytics_screen.dart';
import '../../features/menus/screens/menu_activity_log_screen.dart';
import '../../features/menus/screens/menu_share_screen.dart';
import '../../features/menus/screens/menus_list_screen.dart';
import '../../features/profile/screens/menu_more_screen.dart';
import '../../features/menus/screens/menu_staff_screen.dart';
import '../../features/menus/screens/menu_table_orders_screen.dart';
import '../../features/menus/screens/menu_online_orders_screen.dart';
import '../../features/menus/screens/menu_tables_screen.dart';
import '../../features/subscription/screens/subscription_screen.dart';
import '../../features/profile/screens/payment_history_screen.dart';
import '../../shell/menu_owner_shell.dart';
import '../firebase/firebase_providers.dart';
import 'navigator_keys.dart';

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

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ref.watch(routerRefreshListenableProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refreshListenable,
    observers: [ref.read(firebaseAnalyticsServiceProvider).routeObserver],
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

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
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
        builder: (context, state) => ResetPasswordScreen(
          token: state.uri.queryParameters['token'],
        ),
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
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        builder: (context, state, child) {
          final menuId = int.parse(state.pathParameters['menuId']!);
          return MenuOwnerShell(menuId: menuId, child: child);
        },
        routes: [
          GoRoute(
            path: '/menus/:menuId',
            builder: (context, state) => MenuHubScreen(
              menuId: int.parse(state.pathParameters['menuId']!),
            ),
          ),
          GoRoute(
            path: '/menus/:menuId/categories',
            builder: (context, state) => CategoriesScreen(
              menuId: int.parse(state.pathParameters['menuId']!),
            ),
          ),
          GoRoute(
            path: '/menus/:menuId/items',
            builder: (context, state) => ItemsScreen(
              menuId: int.parse(state.pathParameters['menuId']!),
            ),
          ),
          GoRoute(
            path: '/menus/:menuId/import',
            builder: (context, state) => MenuImportScreen(
              menuId: int.parse(state.pathParameters['menuId']!),
            ),
          ),
          GoRoute(
            path: '/menus/:menuId/more',
            builder: (context, state) => MenuMoreScreen(
              menuId: int.parse(state.pathParameters['menuId']!),
            ),
          ),
        ],
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/share',
        builder: (context, state) => MenuShareScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/analytics',
        builder: (context, state) => MenuAnalyticsScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/subscription',
        builder: (context, state) => SubscriptionScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/payment-history',
        builder: (context, state) {
          final menuId = state.pathParameters['menuId']!;
          return PaymentHistoryScreen(
            menuId: int.parse(menuId),
            fallbackRoute: '/menus/$menuId/more',
          );
        },
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/activity',
        builder: (context, state) => MenuActivityLogScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/action-center',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: MenuActionCenterScreen(
            menuId: int.parse(state.pathParameters['menuId']!),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings',
        builder: (context, state) => MenuSettingsScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings/design',
        builder: (context, state) => MenuDesignScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/settings/media',
        builder: (context, state) => MenuMediaScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/advertisements',
        builder: (context, state) => MenuAdvertisementsScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/tables',
        builder: (context, state) => MenuTablesScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/table-orders',
        builder: (context, state) => MenuTableOrdersScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/online-orders',
        builder: (context, state) => MenuOnlineOrdersScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/staff',
        builder: (context, state) => MenuStaffScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/categories/new',
        builder: (context, state) => CategoryFormScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/categories/:categoryId/edit',
        builder: (context, state) => CategoryFormScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
          categoryId: int.parse(state.pathParameters['categoryId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/items/new',
        builder: (context, state) => ItemFormScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
        ),
      ),
      _menuOverlayRoute(
        path: '/menus/:menuId/items/:itemId/edit',
        builder: (context, state) => ItemFormScreen(
          menuId: int.parse(state.pathParameters['menuId']!),
          itemId: int.parse(state.pathParameters['itemId']!),
        ),
      ),
    ],
  );
});
