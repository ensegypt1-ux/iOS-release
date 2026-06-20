import 'package:go_router/go_router.dart';

import '../routing/navigator_keys.dart';

/// Navigates when the user taps a push notification.
void navigateFromPushData(Map<String, dynamic> data) {
  final router = rootNavigatorKey.currentContext;
  if (router == null) return;

  final goRouter = GoRouter.of(router);
  final event = data['event']?.toString();
  final menuId = data['menuId']?.toString();

  switch (event) {
    case 'new_table_order':
      if (menuId != null) {
        goRouter.go('/menus/$menuId/tables/orders');
      }
      return;
    case 'staff_call':
      if (menuId != null) {
        goRouter.go('/menus/$menuId/staff');
      }
      return;
    case 'payment_completed':
    case 'subscription_expiring':
      if (menuId != null) {
        goRouter.push('/menus/$menuId/subscription');
      } else {
        goRouter.push('/menus');
      }
      return;
    case 'menu_import_completed':
      if (menuId != null) {
        goRouter.go('/menus/$menuId/import');
      }
      return;
    case 'system_alert':
      if (menuId != null) {
        goRouter.push('/menus/$menuId/action-center');
      }
      return;
    default:
      if (menuId != null) {
        goRouter.go('/menus/$menuId');
      }
  }
}
