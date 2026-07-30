import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../theme/app_theme.dart';
import '../providers/notifications_providers.dart';

/// App-bar entry to the inbox, badged with the unread count.
class NotificationsBellAction extends ConsumerWidget {
  const NotificationsBellAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings(ref.watch(localeProvider));
    final unread = ref.watch(ownerUnreadNotificationsProvider);
    final hasUnread = unread > 0;

    return IconButton(
      onPressed: () => context.push('/notifications'),
      tooltip: s.t('notificationsTitle'),
      style: IconButton.styleFrom(
        foregroundColor: hasUnread
            ? AppColors.accentPurple
            : AppColors.textPrimary,
        minimumSize: const Size(40, 40),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Badge(
        isLabelVisible: hasUnread,
        backgroundColor: AppColors.error,
        textColor: Colors.white,
        padding: EdgeInsets.symmetric(
          horizontal: unread > 9 ? 5 : 4,
          vertical: 1,
        ),
        // Keeps the pill snug on the bell instead of floating off-canvas.
        alignment: AlignmentDirectional.topEnd,
        offset: const Offset(2, -2),
        label: Text(
          unread > 99 ? '99+' : '$unread',
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.2,
          ),
        ),
        child: Icon(
          hasUnread
              ? Icons.notifications_rounded
              : Icons.notifications_none_rounded,
          size: 22,
        ),
      ),
    );
  }
}
