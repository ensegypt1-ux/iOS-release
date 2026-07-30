import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error_utils.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart'
    show AppBarAddAction;
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/account_staff_repository.dart';
import '../data/staff_repository.dart';
import '../widgets/staff_form_sheet.dart';

/// Account-level staff management: every member of the account, each with the
/// menus they are granted. Mirrors the web `/dashboard/staff` page.
class AccountStaffScreen extends ConsumerStatefulWidget {
  const AccountStaffScreen({super.key});

  @override
  ConsumerState<AccountStaffScreen> createState() => _AccountStaffScreenState();
}

class _AccountStaffScreenState extends ConsumerState<AccountStaffScreen> {
  List<MenuStaffMember> _staff = const [];
  List<MenuModel> _menus = const [];
  bool _loading = true;
  String? _error;

  /// Set when the API answers 403 `PRO_REQUIRED`/`PLAN_CAPABILITY_REQUIRED`,
  /// so a stale local capability still ends up on the locked screen.
  bool _capabilityDenied = false;

  bool get _isLocked =>
      _capabilityDenied ||
      isProFeatureLocked(
        ref.read(authControllerProvider).user?.subscription,
        ProFeatureKey.staff,
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isLocked) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final locale = ref.read(localeProvider);
      final staffFuture = ref.read(accountStaffRepositoryProvider).fetchStaff();
      final menusFuture = ref
          .read(menusRepositoryProvider)
          .fetchMenus(locale: locale);
      final staff = await staffFuture;
      final menus = await menusFuture;
      if (!mounted) return;
      setState(() {
        _staff = staff;
        _menus = menus;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (isCapabilityDeniedError(e)) {
          _capabilityDenied = true;
          _error = null;
        } else {
          _error = e.toString();
        }
      });
    }
  }

  Future<void> _openForm([MenuStaffMember? member]) async {
    final saved = await showStaffFormSheet(
      context,
      menus: _menus,
      member: member,
    );
    if (saved == true) await _load();
  }

  Future<void> _deleteMember(MenuStaffMember member) async {
    final s = AppStrings(ref.read(localeProvider));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('deleteStaffTitle')),
        content: Text(s.t('deleteStaffMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(accountStaffRepositoryProvider)
          .deleteStaff(
            member.id,
            menuIds: member.menuIds,
            entityName: member.name,
          );
      await _load();
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    }
  }

  List<String> _menuLabelsFor(MenuStaffMember member, String locale) {
    final s = AppStrings(locale);
    final byId = {for (final menu in _menus) menu.id: menu};
    return [
      for (final id in member.menuIds)
        byId[id]?.localizedName(locale) ??
            s.t('staffMenusUnknown').replaceAll('{id}', '$id'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_isLocked) {
      return OwnerScaffold(
        title: s.t('staffTab'),
        showBack: true,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.badge_outlined, size: 48),
                const SizedBox(height: 12),
                Text(s.t('proFeatureStaff'), textAlign: TextAlign.center),
                if (_menus.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => navigateToProSubscription(
                      context,
                      menuId: _menus.first.id,
                    ),
                    child: Text(s.t('proUpgradeTitle')),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return OwnerScaffold(
      title: s.t('staffTab'),
      showBack: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.tune_rounded),
          tooltip: s.t('staffManageRoles'),
          onPressed: () => context.push('/staff/roles'),
        ),
        AppBarAddAction(label: s.t('addStaff'), onPressed: () => _openForm()),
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
    if (_staff.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.groups_outlined,
            title: s.t('staffEmpty'),
            subtitle: _menus.isEmpty
                ? s.t('staffNoMenusAvailable')
                : s.t('staffEmptyDescription'),
            actionLabel: _menus.isEmpty ? null : s.t('addStaff'),
            onAction: _menus.isEmpty ? null : () => _openForm(),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: shellTabContentPadding(context),
      itemCount: _staff.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final member = _staff[index];
        return _AccountStaffCard(
          member: member,
          menuLabels: _menuLabelsFor(member, locale),
          s: s,
          onEdit: () => _openForm(member),
          onDelete: () => _deleteMember(member),
        );
      },
    );
  }
}

class _AccountStaffCard extends StatelessWidget {
  const _AccountStaffCard({
    required this.member,
    required this.menuLabels,
    required this.s,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuStaffMember member;
  final List<String> menuLabels;
  final AppStrings s;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final roleLabel = member.displayRoleName(s.t('staffRoleUnassigned'));
    final roleColor = member.isCashier
        ? const Color(0xFF6D28D9)
        : AppColors.primary;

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
          CircleAvatar(
            radius: 22,
            backgroundColor: roleColor.withValues(alpha: 0.12),
            child: Text(
              member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
              style: TextStyle(color: roleColor, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: roleColor,
                    ),
                  ),
                ),
                if (member.email?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    member.email!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (menuLabels.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.t('staffAssignedMenus'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSubtle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final label in menuLabels)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softPurple,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accentPurple,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  member.isActive ? s.t('staffActive') : s.t('staffInactive'),
                  style: TextStyle(
                    fontSize: 12,
                    color: member.isActive
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
