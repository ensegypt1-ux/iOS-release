import 'package:go_router/go_router.dart';

import '../routing/navigator_keys.dart';
import '../../shell/menu_owner_shell.dart';

/// Express sends the event under `type` (`staffNotify.service.ts`,
/// `notificationService.ts`) and stringifies every data value.
/// `event` is kept as a fallback for the gateway internal sender.
String? pushEventKind(Map<String, dynamic> data) {
  final type = data['type']?.toString().trim();
  if (type != null && type.isNotEmpty) return type;
  final event = data['event']?.toString().trim();
  if (event != null && event.isNotEmpty) return event;
  return null;
}

/// `menuId` arrives as a string in FCM data payloads.
int? pushMenuId(Map<String, dynamic> data) {
  final raw = data['menuId']?.toString().trim();
  if (raw == null || raw.isEmpty) return null;
  final parsed = int.tryParse(raw);
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

/// True when the push concerns order activity and lists should be refreshed.
bool isOrderActivityPush(Map<String, dynamic> data) {
  return switch (pushEventKind(data)) {
    'table_call' || 'new_table_order' || 'staff_call' => true,
    _ => false,
  };
}

/// Navigates when the user taps a push notification.
void navigateFromPushData(Map<String, dynamic> data) {
  final context = rootNavigatorKey.currentContext;
  if (context == null) return;

  final goRouter = GoRouter.of(context);
  final event = pushEventKind(data);
  final menuId = pushMenuId(data);

  switch (event) {
    case 'table_call':
    case 'new_table_order':
    case 'staff_call':
      if (menuId != null) {
        goRouter.go('/menus/$menuId/table-orders');
      }
      return;
    case 'subscription_created':
    case 'subscription_expiring_1d':
    case 'subscription_expiring_5d':
    case 'subscription_expiring':
    case 'subscription_expired':
    case 'downgraded_to_free':
    case 'payment_completed':
      if (menuId != null) {
        goRouter.push('/menus/$menuId/subscription');
      } else {
        goRouter.go('/menus');
      }
      return;
    case 'menu_import_completed':
      if (menuId != null) {
        goRouter.go(menuOwnerTabLocation(MenuOwnerTab.import, menuId));
      }
      return;
    case 'system_alert':
      if (menuId != null) {
        goRouter.push('/menus/$menuId/action-center');
      }
      return;
    default:
      if (menuId != null) {
        goRouter.go(menuOwnerTabLocation(MenuOwnerTab.home, menuId));
      }
  }
}
