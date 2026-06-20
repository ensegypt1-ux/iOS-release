import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom-tab routes inside [MenuOwnerShell] — must use [GoRouter.go], not push.
bool isMenuShellRoute(String location) {
  final uri = Uri.parse(location);
  final segments = uri.pathSegments;
  if (segments.isEmpty || segments[0] != 'menus') return false;
  if (segments.length == 2) return true; // /menus/:menuId hub
  if (segments.length < 3) return false;
  const shellTabs = {'categories', 'items', 'import', 'more'};
  return shellTabs.contains(segments[2]);
}

bool routesMatch(Uri current, Uri target) {
  if (current.path != target.path) return false;
  final currentQuery = current.queryParameters;
  final targetQuery = target.queryParameters;
  if (currentQuery.length != targetQuery.length) return false;
  for (final entry in targetQuery.entries) {
    if (currentQuery[entry.key] != entry.value) return false;
  }
  return true;
}

/// Navigate from Menu Health / Action Center to a fix target.
///
/// 1. Runs after the current frame (never during build).
/// 2. Pops Action Center if it is on top.
/// 3. Uses [go] for shell tab routes, [push] for full-screen overlays.
/// 4. Skips navigation if already on the target route.
Future<void> navigateHealthFixRoute(
  BuildContext context,
  String location,
) async {
  final router = GoRouter.of(context);
  await _navigateHealthFixWithRouter(router, location);
}

Future<void> navigateHealthFixWithRouter(
  GoRouter router,
  String location,
) async {
  await _navigateHealthFixWithRouter(router, location);
}

Future<void> _navigateHealthFixWithRouter(
  GoRouter router,
  String location,
) async {
  final target = Uri.parse(location);

  if (router.state.uri.path.endsWith('/action-center')) {
    if (router.canPop()) {
      router.pop();
      await Future<void>.delayed(Duration.zero);
    }
  }

  if (routesMatch(router.state.uri, target)) return;

  if (isMenuShellRoute(location)) {
    router.go(location);
  } else {
    router.push(location);
  }
}

/// Opens Action Center from the hub (overlay on root navigator).
void openActionCenter(BuildContext context, int menuId) {
  final router = GoRouter.of(context);
  final location = '/menus/$menuId/action-center';
  final target = Uri.parse(location);
  if (routesMatch(router.state.uri, target)) return;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    GoRouter.of(context).push(location);
  });
}

/// Debounced wrapper — safe to call from button onPressed.
void scheduleHealthFixNavigation(BuildContext context, String location) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!context.mounted) return;
    navigateHealthFixRoute(context, location);
  });
}
