import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_display_groups.dart';
import '../data/menu_groups_repository.dart';

/// Returns `true` when the menu was added to a group.
Future<bool?> showAddMenuToGroupSheet(
  BuildContext context, {
  required MenuModel menu,
  required List<MenuGroupSummary> groups,
  required String locale,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddMenuToGroupSheet(
      menu: menu,
      groups: groups,
      locale: locale,
    ),
  );
}

class AddMenuToGroupSheet extends ConsumerStatefulWidget {
  const AddMenuToGroupSheet({
    super.key,
    required this.menu,
    required this.groups,
    required this.locale,
  });

  final MenuModel menu;
  final List<MenuGroupSummary> groups;
  final String locale;

  @override
  ConsumerState<AddMenuToGroupSheet> createState() =>
      _AddMenuToGroupSheetState();
}

class _AddMenuToGroupSheetState extends ConsumerState<AddMenuToGroupSheet> {
  late int _selectedGroupId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedGroupId =
        widget.groups.length == 1 ? widget.groups.first.id : 0;
  }

  bool get _canSubmit => !_submitting && _selectedGroupId > 0;

  Future<void> _submit() async {
    final s = AppStrings(widget.locale);
    if (!_canSubmit) return;

    setState(() => _submitting = true);
    try {
      await ref.read(menuGroupsRepositoryProvider).addMenuToGroup(
            groupId: _selectedGroupId,
            menuId: widget.menu.id,
          );
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('menuGroupAddSuccess'));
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
    final menuName = widget.menu.localizedName(widget.locale);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Text(
                  s.t('menuGroupAddTitle'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  s
                      .t('menuGroupAddDescription')
                      .replaceAll('{name}', menuName),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  s.t('menuGroupPickGroup'),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSubtle,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.groups.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final group = widget.groups[index];
                      final selected = _selectedGroupId == group.id;
                      return Material(
                        color: selected
                            ? AppColors.softPurple
                            : AppColors.pageBackground,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _submitting
                              ? null
                              : () => setState(
                                    () => _selectedGroupId = group.id,
                                  ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  color: selected
                                      ? AppColors.accentPurple
                                      : AppColors.textSubtle,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        group.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        s
                                            .t('menuGroupMemberCount')
                                            .replaceAll(
                                              '{count}',
                                              '${group.menuIds.length}',
                                            ),
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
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
                        onPressed: _canSubmit ? _submit : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accentPurple,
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
                            : Text(s.t('menuGroupAddSubmit')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
