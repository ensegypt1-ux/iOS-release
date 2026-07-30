import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_display_groups.dart';
import '../data/menu_groups_repository.dart';

/// Returns `true` when the menu was removed (or the group dissolved).
Future<bool?> showRemoveMenuFromGroupSheet(
  BuildContext context, {
  required MenuModel menu,
  required List<MenuModel> menus,
  required String locale,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => RemoveMenuFromGroupSheet(
      menu: menu,
      menus: menus,
      locale: locale,
    ),
  );
}

class RemoveMenuFromGroupSheet extends ConsumerStatefulWidget {
  const RemoveMenuFromGroupSheet({
    super.key,
    required this.menu,
    required this.menus,
    required this.locale,
  });

  final MenuModel menu;
  final List<MenuModel> menus;
  final String locale;

  @override
  ConsumerState<RemoveMenuFromGroupSheet> createState() =>
      _RemoveMenuFromGroupSheetState();
}

class _RemoveMenuFromGroupSheetState
    extends ConsumerState<RemoveMenuFromGroupSheet> {
  bool _submitting = false;

  Future<void> _confirm() async {
    final s = AppStrings(widget.locale);
    final meta = resolveMenuGroupMeta(widget.menu);
    final groupId = meta.groupId;
    if (groupId == null || _submitting) return;

    final remainingIds = widget.menus
        .where((m) => m.menuGroupId == groupId && m.id != widget.menu.id)
        .map((m) => m.id)
        .toList();
    final willDissolve = remainingIds.length < 2;

    setState(() => _submitting = true);
    try {
      await ref.read(menuGroupsRepositoryProvider).updateMembership(
            groupId: groupId,
            menuIds: remainingIds,
          );
      if (!mounted) return;
      EnsmenuNotification.success(
        context,
        willDissolve
            ? s.t('menuGroupRemoveDissolvedSuccess')
            : s.t('menuGroupRemoveSuccess'),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final isRtl = widget.locale == 'ar';
    final meta = resolveMenuGroupMeta(widget.menu);
    final menuName = widget.menu.localizedName(widget.locale);
    final groupName = meta.groupName ?? '';
    final willDissolve = (meta.memberCount ?? 0) <= 2;
    final description = willDissolve
        ? s
            .t('menuGroupRemoveDissolveDescription')
            .replaceAll('{name}', menuName)
            .replaceAll('{group}', groupName)
        : s
            .t('menuGroupRemoveDescription')
            .replaceAll('{name}', menuName)
            .replaceAll('{group}', groupName);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('menuGroupRemoveTitle'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pageBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  menuName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(s.t('cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submitting ? null : _confirm,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.error,
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(s.t('menuGroupRemoveSubmit')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
