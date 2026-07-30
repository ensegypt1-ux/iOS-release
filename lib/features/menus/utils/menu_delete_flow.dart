import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/dashboard/delete_entity_confirm_dialog.dart';
import '../providers/menus_list_providers.dart';

/// Confirms, deletes a menu, refreshes the list, and returns to `/menus`.
Future<void> deleteMenuAndReturnToList({
  required BuildContext context,
  required WidgetRef ref,
  required int menuId,
  required String menuName,
  required String locale,
  bool navigateToList = true,
}) async {
  final s = AppStrings(locale);
  final confirmed = await showDeleteEntityConfirmDialog(
    context: context,
    title: s.t('deleteConfirmTitle'),
    message: '${s.t('deletePermanentInstruction')} «$menuName»',
    typeConfirmLabel: s.t('typeMenuNameToConfirm'),
    confirmPlaceholder: menuName,
    cancelLabel: s.t('cancel'),
    confirmDeleteLabel: s.t('confirmDeleteAction'),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    await ref.read(menusRepositoryProvider).deleteMenu(menuId);
    notifyMenusListChanged(ref, successMessage: s.t('deleteSuccess'));
    if (!context.mounted) return;
    if (navigateToList) {
      context.go('/menus');
    }
  } catch (e) {
    if (context.mounted) {
      EnsmenuNotification.error(context, e.toString());
    }
  }
}
