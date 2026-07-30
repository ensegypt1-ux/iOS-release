import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/menu/staff_role_errors.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../data/staff_roles_repository.dart';

/// Human-readable localization key for a static staff permission key.
String staffPermissionL10nKey(String permissionKey) {
  final normalized = permissionKey.replaceAll(':', '_').replaceAll('-', '_');
  return 'perm_$normalized';
}

/// Human-readable localization key for a permission description.
String staffPermissionDescL10nKey(String permissionKey) {
  final normalized = permissionKey.replaceAll(':', '_').replaceAll('-', '_');
  return 'permDesc_$normalized';
}

/// Human-readable localization key for a permission group.
String staffPermissionGroupL10nKey(String group) => 'permGroup_$group';

/// [duplicate] pre-fills from [role] but creates a new editable role — the only
/// way to change a seeded (`isDefault`) role, which upstream rejects on write.
Future<bool?> showStaffRoleFormSheet(
  BuildContext context, {
  required StaffPermissionsCatalog catalog,
  StaffRole? role,
  bool duplicate = false,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.pageBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => StaffRoleFormSheet(
      catalog: catalog,
      role: role,
      duplicate: duplicate,
    ),
  );
}

class StaffRoleFormSheet extends ConsumerStatefulWidget {
  const StaffRoleFormSheet({
    super.key,
    required this.catalog,
    this.role,
    this.duplicate = false,
  });

  final StaffPermissionsCatalog catalog;
  final StaffRole? role;
  final bool duplicate;

  @override
  ConsumerState<StaffRoleFormSheet> createState() => _StaffRoleFormSheetState();
}

class _StaffRoleFormSheetState extends ConsumerState<StaffRoleFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _nameEn;
  late Set<String> _selected;
  bool _saving = false;
  bool _touched = false;
  bool _copySuffixApplied = false;
  String? _error;

  bool get _isEdit => widget.role != null && !widget.duplicate;

  bool get _isValid => _name.text.trim().isNotEmpty && _selected.isNotEmpty;

  Set<String> get _locked => widget.catalog.lockedDependencyKeys(_selected);

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.role?.name ?? '');
    _nameEn = TextEditingController(text: widget.role?.nameEn ?? '');
    _selected = {...widget.role?.permissions ?? const []};
    _name.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.duplicate || _copySuffixApplied) return;
    _copySuffixApplied = true;
    // Names are unique per account, so a straight copy would be rejected.
    final s = AppStrings(ref.read(localeProvider));
    String suffixed(String value) =>
        s.t('roleCopySuffix').replaceAll('{name}', value);
    if (_name.text.trim().isNotEmpty) {
      _name.text = suffixed(_name.text.trim());
    }
    final english = _nameEn.text.trim();
    if (english.isNotEmpty) _nameEn.text = suffixed(english);
  }

  @override
  void dispose() {
    _name.removeListener(_onChanged);
    _name.dispose();
    _nameEn.dispose();
    super.dispose();
  }

  void _togglePermission(String key) {
    final locked = _locked;
    setState(() {
      if (_selected.contains(key)) {
        if (locked.contains(key)) return;
        _selected.remove(key);
      } else {
        _selected = {
          ...widget.catalog.expandWithDependencies([..._selected, key]),
        };
      }
    });
  }

  void _selectAll() {
    setState(() {
      _selected = {for (final p in widget.catalog.permissions) p.key};
    });
  }

  void _clearAll() {
    setState(() => _selected = {});
  }

  void _toggleGroup(List<StaffPermissionMeta> perms, bool select) {
    setState(() {
      if (select) {
        final next = {..._selected, for (final p in perms) p.key};
        _selected = {...widget.catalog.expandWithDependencies(next)};
      } else {
        final keys = perms.map((p) => p.key).toSet();
        final remaining = [
          for (final key in _selected)
            if (!keys.contains(key)) key,
        ];
        // Re-expand so dependencies still required by remaining selections stay.
        _selected = {...widget.catalog.expandWithDependencies(remaining)};
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _touched = true);
    if (!_isValid) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(staffRolesRepositoryProvider);
      final permissions = _selected.toList();
      if (_isEdit) {
        await repo.updateRole(
          widget.role!.id,
          name: _name.text,
          nameEn: _nameEn.text,
          permissions: permissions,
        );
      } else {
        await repo.createRole(
          name: _name.text,
          nameEn: _nameEn.text,
          permissions: permissions,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = staffRoleErrorMessage(
            e,
            AppStrings(ref.read(localeProvider)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final byGroup = widget.catalog.permissionsByGroup();
    final orderedGroups = widget.catalog.groups.isNotEmpty
        ? widget.catalog.groups
        : byGroup.keys.toList();
    final locked = _locked;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.55,
        maxChildSize: 0.96,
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
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.softPurple,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _isEdit
                            ? Icons.edit_outlined
                            : Icons.add_moderator_outlined,
                        color: AppColors.accentPurple.withValues(alpha: 0.9),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.duplicate
                                ? s.t('duplicateRoleTitle')
                                : (_isEdit
                                      ? s.t('editRoleTitle')
                                      : s.t('addRole')),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.t('roleFormSubtitle'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: s.t('cancel'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    formScrollBottomPadding(context) + keyboardInset,
                  ),
                  children: [
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    FormSectionCard(
                      title: s.t('roleNameLabel'),
                      leadingIcon: Icons.badge_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextFormField(
                            label: s.t('roleNameLabel'),
                            controller: _name,
                            hint: s.t('roleNamePlaceholder'),
                            textCapitalization: TextCapitalization.words,
                          ),
                          if (_touched && _name.text.trim().isEmpty)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(top: 6),
                              child: Text(
                                s.t('staffNameRequired'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextFormField(
                            label: s.t('roleNameEnLabel'),
                            controller: _nameEn,
                            hint: s.t('roleNameEnPlaceholder'),
                            textCapitalization: TextCapitalization.words,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FormSectionCard(
                      title: s.t('rolePermissionsTitle'),
                      subtitle: s.t('rolePermissionsSubtitle'),
                      leadingIcon: Icons.checklist_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PermissionsToolbar(
                            s: s,
                            onSelectAll: _saving ? null : _selectAll,
                            onClearAll: _saving ? null : _clearAll,
                          ),
                          const SizedBox(height: 8),
                          for (var i = 0; i < orderedGroups.length; i++) ...[
                            if ((byGroup[orderedGroups[i]] ?? const [])
                                .isNotEmpty) ...[
                              if (i > 0) const SizedBox(height: 8),
                              _PermissionGroupCard(
                                s: s,
                                group: orderedGroups[i],
                                permissions:
                                    byGroup[orderedGroups[i]] ?? const [],
                                selected: _selected,
                                locked: locked,
                                enabled: !_saving,
                                onTogglePermission: _togglePermission,
                                onToggleGroup: _toggleGroup,
                              ),
                            ],
                          ],
                          if (_touched && _selected.isEmpty)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(top: 6),
                              child: Text(
                                s.t('rolePermissionsRequired'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.98),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.border.withValues(alpha: 0.8),
                    ),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppSecondaryButton(
                          label: s.t('cancel'),
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: AppPrimaryButton(
                          label: _isEdit ? s.t('save') : s.t('create'),
                          loading: _saving,
                          onPressed: _isValid ? _save : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PermissionsToolbar extends StatelessWidget {
  const _PermissionsToolbar({
    required this.s,
    this.onSelectAll,
    this.onClearAll,
  });

  final AppStrings s;
  final VoidCallback? onSelectAll;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: AppColors.textSubtle.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                s.t('staffPermDependencyHint'),
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            TextButton(
              onPressed: onSelectAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.accentPurple,
              ),
              child: Text(
                s.t('staffPermSelectAll'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '·',
              style: TextStyle(
                color: AppColors.border.withValues(alpha: 0.9),
                fontWeight: FontWeight.w700,
              ),
            ),
            TextButton(
              onPressed: onClearAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.textSecondary,
              ),
              child: Text(
                s.t('staffPermClearAll'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PermissionGroupCard extends StatelessWidget {
  const _PermissionGroupCard({
    required this.s,
    required this.group,
    required this.permissions,
    required this.selected,
    required this.locked,
    required this.enabled,
    required this.onTogglePermission,
    required this.onToggleGroup,
  });

  final AppStrings s;
  final String group;
  final List<StaffPermissionMeta> permissions;
  final Set<String> selected;
  final Set<String> locked;
  final bool enabled;
  final ValueChanged<String> onTogglePermission;
  final void Function(List<StaffPermissionMeta> perms, bool select)
  onToggleGroup;

  @override
  Widget build(BuildContext context) {
    final selectedInGroup = permissions
        .where((p) => selected.contains(p.key))
        .length;
    final total = permissions.length;
    final allSelected = selectedInGroup == total && total > 0;
    final noneSelected = selectedInGroup == 0;
    final groupValue = allSelected
        ? true
        : noneSelected
        ? false
        : null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppColors.pageBackground.withValues(alpha: 0.65),
            child: InkWell(
              onTap: enabled
                  ? () => onToggleGroup(permissions, !allSelected)
                  : null,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: Checkbox(
                        tristate: true,
                        value: groupValue,
                        onChanged: enabled
                            ? (_) => onToggleGroup(permissions, !allSelected)
                            : null,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.t(staffPermissionGroupL10nKey(group)),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      s
                          .t('staffPermGroupSelectedCount')
                          .replaceAll('{selected}', '$selectedInGroup')
                          .replaceAll('{total}', '$total'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: allSelected
                            ? AppColors.accentPurple
                            : AppColors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (var i = 0; i < permissions.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: AppColors.border.withValues(alpha: 0.55),
              ),
            _PermissionTile(
              s: s,
              permission: permissions[i],
              checked: selected.contains(permissions[i].key),
              isLocked:
                  selected.contains(permissions[i].key) &&
                  locked.contains(permissions[i].key),
              enabled: enabled,
              onToggle: () => onTogglePermission(permissions[i].key),
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.s,
    required this.permission,
    required this.checked,
    required this.isLocked,
    required this.enabled,
    required this.onToggle,
  });

  final AppStrings s;
  final StaffPermissionMeta permission;
  final bool checked;
  final bool isLocked;
  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final canTap = enabled && !isLocked;

    return Material(
      color: checked
          ? AppColors.softPurple.withValues(alpha: 0.35)
          : Colors.transparent,
      child: InkWell(
        onTap: canTap ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: checked,
                  onChanged: canTap ? (_) => onToggle() : null,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.t(staffPermissionL10nKey(permission.key)),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: isLocked
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isLocked) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: s.t('staffPermLockedByDependency'),
                            child: Icon(
                              Icons.lock_outline_rounded,
                              size: 13,
                              color: AppColors.textSubtle.withValues(
                                alpha: 0.9,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.t(staffPermissionDescL10nKey(permission.key)),
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: AppColors.textSecondary,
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
  }
}
