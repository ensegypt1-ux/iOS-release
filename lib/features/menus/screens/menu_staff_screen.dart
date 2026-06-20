import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart' show navigateToProSubscription;
import '../../../shared/widgets/menu_ui.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/staff_repository.dart';
import '../widgets/staff_form_sheet.dart';

class MenuStaffScreen extends ConsumerStatefulWidget {
  const MenuStaffScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuStaffScreen> createState() => _MenuStaffScreenState();
}

class _MenuStaffScreenState extends ConsumerState<MenuStaffScreen> {
  List<MenuStaffMember> _staff = [];
  bool _loading = true;
  String? _error;

  bool get _isProLocked => isProFeatureLocked(
        ref.read(authControllerProvider).user?.subscription,
        ProFeatureKey.staff,
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_isProLocked) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await ref.read(staffRepositoryProvider).fetchStaff(widget.menuId);
      if (!mounted) return;
      setState(() {
        _staff = list;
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

  Future<void> _openForm([MenuStaffMember? member]) async {
    final saved = await showStaffFormSheet(
      context,
      menuId: widget.menuId,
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(staffRepositoryProvider).deleteStaff(
            widget.menuId,
            member.id,
            entityName: member.name,
          );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    if (_isProLocked) {
      return OwnerTabScaffold(
        menuId: widget.menuId,
        title: s.t('staffTab'),
        fallbackRoute: '/menus/${widget.menuId}/more',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.badge_outlined, size: 48),
                const SizedBox(height: 12),
                Text(s.t('proFeatureStaff'), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => navigateToProSubscription(
                    context,
                    menuId: widget.menuId,
                  ),
                  child: Text(s.t('proUpgradeTitle')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: s.t('staffTab'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _load,
      additionalAppBarActions: [
        AppBarAddAction(
          label: s.t('addStaff'),
          onPressed: () => _openForm(),
        ),
      ],
      body: _buildBody(context, s),
    );
  }

  Widget _buildBody(BuildContext context, AppStrings s) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(s.t('retry'))),
          ],
        ),
      );
    }
    if (_staff.isEmpty) {
      return ListView(
        padding: shellTabContentPadding(context),
        children: [
          MenuEmptyState(
            icon: Icons.groups_outlined,
            title: s.t('staffEmpty'),
            subtitle: s.t('staffEmptyDescription'),
            actionLabel: s.t('addStaff'),
            onAction: () => _openForm(),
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
        return _StaffCard(
          member: member,
          s: s,
          onEdit: () => _openForm(member),
          onDelete: () => _deleteMember(member),
        );
      },
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.s,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuStaffMember member;
  final AppStrings s;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final roleLabel =
        member.isCashier ? s.t('staffRoleCashier') : s.t('staffRoleWaiter');
    final roleColor =
        member.isCashier ? const Color(0xFF6D28D9) : AppColors.primary;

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
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    roleLabel,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: roleColor),
                  ),
                ),
                if (member.email?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 6),
                  Text(
                    member.email!,
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  member.isActive ? s.t('staffActive') : s.t('staffInactive'),
                  style: TextStyle(
                    fontSize: 12,
                    color: member.isActive ? AppColors.success : AppColors.textSecondary,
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
