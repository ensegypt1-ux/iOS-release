import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import '../data/notifications_repository.dart';
import '../models/owner_notification.dart';

final ownerNotificationsProvider =
    AsyncNotifierProvider<OwnerNotificationsController, OwnerNotificationInbox>(
      OwnerNotificationsController.new,
    );

/// The inbox, with optimistic local updates for read and delete.
///
/// Every write is mirrored locally first so the badge and the list settle
/// immediately; a failure reloads from the server rather than guessing.
class OwnerNotificationsController extends AsyncNotifier<OwnerNotificationInbox> {
  @override
  Future<OwnerNotificationInbox> build() async {
    final status = ref.watch(
      authControllerProvider.select((auth) => auth.status),
    );
    if (status != AuthStatus.authenticated) {
      return const OwnerNotificationInbox();
    }
    return ref.read(notificationsRepositoryProvider).fetchInbox();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(notificationsRepositoryProvider).fetchInbox(),
    );
  }

  Future<void> markRead(int id) async {
    final current = state.asData?.value;
    if (current == null) return;
    final target = _find(current.notifications, id);
    if (target == null || target.isRead) return;

    _apply(
      current.notifications
          .map(
            (notification) => notification.id == id
                ? notification.copyWith(isRead: true, readAt: DateTime.now())
                : notification,
          )
          .toList(),
      current.unreadCount - 1,
    );

    try {
      await ref.read(notificationsRepositoryProvider).markRead(id);
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markAllRead() async {
    final current = state.asData?.value;
    if (current == null || current.unreadCount == 0) return;

    _apply(
      current.notifications
          .map(
            (notification) => notification.isRead
                ? notification
                : notification.copyWith(isRead: true, readAt: DateTime.now()),
          )
          .toList(),
      0,
    );

    try {
      await ref.read(notificationsRepositoryProvider).markAllRead();
    } catch (_) {
      await refresh();
    }
  }

  Future<void> remove(int id) async {
    final current = state.asData?.value;
    if (current == null) return;
    final target = _find(current.notifications, id);
    if (target == null) return;

    _apply(
      current.notifications
          .where((notification) => notification.id != id)
          .toList(),
      target.isRead ? current.unreadCount : current.unreadCount - 1,
    );

    try {
      await ref.read(notificationsRepositoryProvider).remove(id);
    } catch (_) {
      await refresh();
      rethrow;
    }
  }

  OwnerNotification? _find(List<OwnerNotification> notifications, int id) {
    for (final notification in notifications) {
      if (notification.id == id) return notification;
    }
    return null;
  }

  void _apply(List<OwnerNotification> notifications, int unreadCount) {
    state = AsyncValue.data(
      OwnerNotificationInbox(
        notifications: notifications,
        unreadCount: unreadCount < 0 ? 0 : unreadCount,
      ),
    );
  }
}

/// Badge source. Zero while loading or signed out, so the bell never flickers
/// a stale count.
final ownerUnreadNotificationsProvider = Provider<int>((ref) {
  return ref.watch(ownerNotificationsProvider).asData?.value.unreadCount ?? 0;
});
