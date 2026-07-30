import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/notification_navigation.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/menus/data/account_menus_repository.dart';
import '../../../features/menus/data/activity_log_display.dart'
    show formatAuditActivityTime;
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/notifications_repository.dart';
import '../models/owner_notification.dart';
import '../providers/notifications_providers.dart';

/// The owner's in-app inbox.
///
/// Upstream keeps only the newest [kOwnerNotificationsLimit] rows and offers no
/// paging, so this is a single capped list with a footer that says so rather
/// than an infinite scroll that would silently stop.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final inbox = ref.watch(ownerNotificationsProvider);
    final unread = inbox.asData?.value.unreadCount ?? 0;

    return OwnerScaffold(
      title: s.t('notificationsTitle'),
      showBack: true,
      actions: [
        if (unread > 0)
          IconButton(
            icon: const Icon(Icons.done_all_rounded),
            tooltip: s.t('notificationsMarkAllRead'),
            onPressed: () =>
                ref.read(ownerNotificationsProvider.notifier).markAllRead(),
          ),
      ],
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(ownerNotificationsProvider.notifier).refresh(),
        child: inbox.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (error, _) => ListView(
            padding: shellTabContentPadding(context),
            children: [
              const SizedBox(height: AppSpacing.xl),
              Text('$error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Center(
                child: FilledButton(
                  onPressed: () =>
                      ref.read(ownerNotificationsProvider.notifier).refresh(),
                  child: Text(s.t('retry')),
                ),
              ),
            ],
          ),
          data: (data) => _buildList(context, ref, s, locale, data),
        ),
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    AppStrings s,
    String locale,
    OwnerNotificationInbox inbox,
  ) {
    if (inbox.notifications.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.notifications_none_rounded,
            title: s.t('notificationsEmpty'),
            subtitle: s.t('notificationsEmptyDescription'),
          ),
        ],
      );
    }

    final atCap = inbox.notifications.length >= kOwnerNotificationsLimit;

    return ListView.separated(
      padding: shellTabContentPadding(context),
      itemCount: inbox.notifications.length + (atCap ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index >= inbox.notifications.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              s
                  .t('notificationsCapNote')
                  .replaceAll('{count}', '$kOwnerNotificationsLimit'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSubtle,
              ),
            ),
          );
        }

        final notification = inbox.notifications[index];
        return Dismissible(
          key: ValueKey('notification-${notification.id}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: AlignmentDirectional.centerEnd,
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.delete_outline, color: AppColors.error),
          ),
          onDismissed: (_) => _delete(context, ref, s, notification.id),
          child: _NotificationCard(
            notification: notification,
            s: s,
            locale: locale,
            onTap: () => _open(context, ref, notification),
          ),
        );
      },
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AppStrings s,
    int id,
  ) async {
    try {
      await ref.read(ownerNotificationsProvider.notifier).remove(id);
    } catch (_) {
      if (context.mounted) {
        EnsmenuNotification.error(context, s.t('notificationsDeleteFailed'));
      }
    }
  }

  /// Marks read, then reuses the push routing table so a tap here lands
  /// exactly where the same event would from a notification tray.
  void _open(BuildContext context, WidgetRef ref, OwnerNotification item) {
    ref.read(ownerNotificationsProvider.notifier).markRead(item.id);

    final menuId = _menuIdFor(ref, item);
    navigateFromPushData({
      'type': item.type,
      if (menuId != null) 'menuId': '$menuId',
    });
  }

  /// Subscription notifications carry no menu, but the screens they route to
  /// are all menu-scoped, so the account's first menu stands in.
  int? _menuIdFor(WidgetRef ref, OwnerNotification item) {
    final fromMetadata =
        int.tryParse(item.metadata['menuId']?.toString() ?? '') ?? 0;
    if (fromMetadata > 0) return fromMetadata;
    final menus = ref.read(accountMenusProvider).asData?.value ?? const [];
    return menus.isEmpty ? null : menus.first.id;
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.s,
    required this.locale,
    required this.onTap,
  });

  final OwnerNotification notification;
  final AppStrings s;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final title = notification.titleFor(locale);
    final message = notification.messageFor(locale);
    final createdAt = notification.createdAt;

    return Material(
      color: unread ? AppColors.softPurple : AppColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: unread ? AppColors.accentPurple : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _iconFor(notification.type),
                color: unread ? AppColors.accentPurple : AppColors.textSubtle,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title.isEmpty ? notification.type : title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentPurple,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              s.t('notificationsNew'),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (message.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        message,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (createdAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        formatAuditActivityTime(
                          createdAt.toIso8601String(),
                          locale,
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSubtle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String type) => switch (type) {
    'subscription_created' => Icons.workspace_premium_rounded,
    'subscription_expiring_5d' ||
    'subscription_expiring_1d' ||
    'subscription_expiring' => Icons.schedule_rounded,
    'downgraded_to_free' || 'subscription_expired' => Icons.trending_down_rounded,
    _ => Icons.notifications_none_rounded,
  };
}
