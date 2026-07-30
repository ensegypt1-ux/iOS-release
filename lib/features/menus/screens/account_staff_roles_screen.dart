import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/menu/staff_role_errors.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart'
    show AppBarAddAction;
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/staff_roles_repository.dart';
import '../widgets/staff_role_form_sheet.dart';

/// Account-level role catalog. Roles are owned by the account and apply on
/// every menu a member is granted, so this screen is not menu-scoped.
class AccountStaffRolesScreen extends ConsumerStatefulWidget {
  const AccountStaffRolesScreen({super.key});

  @override
  ConsumerState<AccountStaffRolesScreen> createState() =>
      _AccountStaffRolesScreenState();
}

class _AccountStaffRolesScreenState
    extends ConsumerState<AccountStaffRolesScreen> {
  List<StaffRole> _roles = const [];
  StaffPermissionsCatalog _catalog = StaffPermissionsCatalog.empty;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(staffRolesRepositoryProvider);
      final results = await Future.wait([
        repo.fetchRoles(),
        repo.fetchPermissionsCatalog(),
      ]);
      if (!mounted) return;
      setState(() {
        _roles = results[0] as List<StaffRole>;
        _catalog = results[1] as StaffPermissionsCatalog;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _openForm({StaffRole? role, bool duplicate = false}) async {
    final saved = await showStaffRoleFormSheet(
      context,
      catalog: _catalog,
      role: role,
      duplicate: duplicate,
    );
    if (saved == true) await _load();
  }

  Future<void> _deleteRole(StaffRole role) async {
    final s = AppStrings(ref.read(localeProvider));
    final blockedMessage = role.isDefault
        ? s.t('roleErrorDefaultReadOnly')
        : (role.isInUse ? s.t('deleteRoleInUseMessage') : null);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('deleteRoleTitle')),
        content: Text(blockedMessage ?? s.t('deleteRoleMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: blockedMessage != null
                ? null
                : () => Navigator.pop(ctx, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(staffRolesRepositoryProvider).deleteRole(role.id);
      await _load();
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, staffRoleErrorMessage(e, s));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return OwnerScaffold(
      title: s.t('staffRolesTitle'),
      showBack: true,
      fallbackRoute: '/staff',
      actions: [
        AppBarAddAction(label: s.t('addRole'), onPressed: () => _openForm()),
      ],
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(context, s, locale),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppStrings s, String locale) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          const SizedBox(height: AppSpacing.xl),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(onPressed: _load, child: Text(s.t('retry'))),
          ),
        ],
      );
    }
    if (_roles.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.badge_outlined,
            title: s.t('staffRolesEmpty'),
            subtitle: s.t('staffRolesEmptyDescription'),
            actionLabel: s.t('addRole'),
            onAction: _openForm,
          ),
        ],
      );
    }

    return ListView.separated(
      padding: shellTabContentPadding(context),
      itemCount: _roles.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final role = _roles[index];
        return _RoleCard(
          role: role,
          s: s,
          locale: locale,
          onEdit: role.isDefault ? null : () => _openForm(role: role),
          onDuplicate: () => _openForm(role: role, duplicate: true),
          onDelete: role.isDefault ? null : () => _deleteRole(role),
        );
      },
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.s,
    required this.locale,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
  });

  final StaffRole role;
  final AppStrings s;
  final String locale;

  /// Null for seeded roles — upstream rejects edit and delete on them.
  final VoidCallback? onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.badge_outlined,
              color: AppColors.accentPurple.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        role.displayName(locale),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (role.isDefault) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.pageBackground,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          s.t('roleDefaultBadge'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSubtle,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  s
                      .t('staffRolePermissionsCount')
                      .replaceAll('{count}', '${role.permissions.length}'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    s
                        .t('staffRoleStaffCount')
                        .replaceAll('{count}', '${role.staffCount}'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (role.isDefault) ...[
                  const SizedBox(height: 6),
                  Text(
                    s.t('roleDefaultReadOnlyHint'),
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      color: AppColors.textSubtle,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.copy_all_outlined),
            tooltip: s.t('duplicateRole'),
            onPressed: onDuplicate,
          ),
          if (!role.isDefault) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: role.isInUse ? AppColors.textSubtle : AppColors.error,
              ),
              onPressed: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
