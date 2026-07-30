import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_text_field.dart' show AppTextFormField;
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_display_groups.dart';
import '../data/menu_groups_repository.dart';

/// Returns `true` when the group was updated or dissolved.
Future<bool?> showManageMenuGroupSheet(
  BuildContext context, {
  required MenuGroupSummary group,
  required List<MenuModel> menus,
  required String locale,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ManageMenuGroupSheet(
      group: group,
      menus: menus,
      locale: locale,
    ),
  );
}

class ManageMenuGroupSheet extends ConsumerStatefulWidget {
  const ManageMenuGroupSheet({
    super.key,
    required this.group,
    required this.menus,
    required this.locale,
  });

  final MenuGroupSummary group;
  final List<MenuModel> menus;
  final String locale;

  @override
  ConsumerState<ManageMenuGroupSheet> createState() =>
      _ManageMenuGroupSheetState();
}

class _ManageMenuGroupSheetState extends ConsumerState<ManageMenuGroupSheet> {
  late final TextEditingController _nameController;
  late final Set<int> _selectedIds;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.group.name);
    _selectedIds = {...widget.group.menuIds};
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<MenuModel> get _addable => menusAvailableToJoinGroup(widget.menus);

  List<MenuModel> get _allSelectable {
    final inGroup = widget.menus
        .where((m) => widget.group.menuIds.contains(m.id))
        .toList();
    return [...inGroup, ..._addable];
  }

  bool get _nameChanged =>
      _nameController.text.trim() != widget.group.name.trim();

  bool get _membershipChanged {
    if (_selectedIds.length != widget.group.menuIds.length) return true;
    return _selectedIds.any((id) => !widget.group.menuIds.contains(id));
  }

  bool get _willDissolve => _selectedIds.length < 2;

  bool get _canSubmit =>
      !_submitting &&
      (_nameChanged || _membershipChanged) &&
      (_selectedIds.length >= 2 || _willDissolve) &&
      (_willDissolve || _nameController.text.trim().isNotEmpty);

  Future<void> _submit() async {
    final s = AppStrings(widget.locale);
    if (!_canSubmit) return;

    setState(() => _submitting = true);
    final repo = ref.read(menuGroupsRepositoryProvider);
    try {
      if (_willDissolve) {
        await repo.deleteGroup(widget.group.id);
        if (!mounted) return;
        EnsmenuNotification.success(context, s.t('menuGroupDissolveSuccess'));
        Navigator.of(context).pop(true);
        return;
      }

      await repo.updateGroup(
        widget.group.id,
        name: _nameChanged ? _nameController.text.trim() : null,
        menuIds: _membershipChanged ? _selectedIds.toList() : null,
      );
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('menuGroupUpdateSuccess'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _dissolve() async {
    final s = AppStrings(widget.locale);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('menuGroupDissolveTitle')),
        content: Text(s.t('menuGroupDissolveConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(s.t('menuGroupDissolveAction')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await ref.read(menuGroupsRepositoryProvider).deleteGroup(widget.group.id);
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('menuGroupDissolveSuccess'));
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
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final title = s
        .t('menuGroupManageTitle')
        .replaceAll('{name}', widget.group.name);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.t('menuGroupManageDescription'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      AppTextFormField(
                        controller: _nameController,
                        label: s.t('menuGroupNameLabel'),
                        hint: s.t('menuGroupNamePlaceholder'),
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (_addable.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            s.t('menuGroupNoMoreMenusHint'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ..._allSelectable.map((menu) {
                        final selected = _selectedIds.contains(menu.id);
                        final wasMember =
                            widget.group.menuIds.contains(menu.id);
                        return CheckboxListTile(
                          value: selected,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            menu.localizedName(widget.locale),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: wasMember
                              ? Text(
                                  s.t('menuGroupMemberBadge'),
                                  style: const TextStyle(
                                    color: AppColors.accentPurple,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : Text(
                                  menu.slug,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSubtle,
                                    fontSize: 12,
                                  ),
                                ),
                          onChanged: _submitting
                              ? null
                              : (value) {
                                  setState(() {
                                    if (value == true) {
                                      _selectedIds.add(menu.id);
                                    } else {
                                      _selectedIds.remove(menu.id);
                                    }
                                  });
                                },
                        );
                      }),
                      if (_willDissolve && _membershipChanged) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          s.t('menuGroupDissolveWarning'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.warning),
                        ),
                      ],
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s
                              .t('menuGroupSelectedCount')
                              .replaceAll(
                                '{count}',
                                '${_selectedIds.length}',
                              ),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _submitting ? null : _dissolve,
                          child: Text(
                            s.t('menuGroupDissolveAction'),
                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),
                        const SizedBox(height: 4),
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
                                    : Text(s.t('save')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
