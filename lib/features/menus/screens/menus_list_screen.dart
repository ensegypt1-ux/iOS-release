import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../features/auth/utils/owner_logout.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/auth_user.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart'
    show AppBarAddAction;
import '../../../shared/widgets/owner_menu_card.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/menus_home_theme.dart';
import '../data/menu_display_groups.dart';
import '../providers/menus_list_providers.dart';
import '../utils/menu_delete_flow.dart';
import '../widgets/add_menu_to_group_sheet.dart';
import '../widgets/copy_menu_sheet.dart';
import '../widgets/create_menu_group_sheet.dart';
import '../widgets/free_plan_switch_menu_dialog.dart';
import '../widgets/manage_menu_group_sheet.dart';
import '../widgets/menu_group_section.dart';
import '../widgets/menu_limit_reached_dialog.dart';
import '../widgets/menus_plan_status_banner.dart';
import '../widgets/remove_menu_from_group_sheet.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../auth/widgets/email_verification_banner.dart';
import '../../notifications/widgets/notifications_bell_action.dart';

class MenusListScreen extends ConsumerStatefulWidget {
  const MenusListScreen({super.key});

  @override
  ConsumerState<MenusListScreen> createState() => _MenusListScreenState();
}

class _MenusListScreenState extends ConsumerState<MenusListScreen> {
  List<MenuModel> _menus = [];

  /// Single source of truth from GET `/owner/user/subscription` (web parity).
  SubscriptionInfo? _subscription;
  int _maxMenus = 1;
  bool _loading = true;
  String? _error;
  int? _togglingMenuId;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showNoticeIfPending();
    });
  }

  SubscriptionInfo? _parseSubscriptionResponse(Map<String, dynamic> sub) {
    final subscriptionMap = sub['subscription'] as Map?;
    if (subscriptionMap == null) return null;
    return SubscriptionInfo.fromJson(
      Map<String, dynamic>.from(subscriptionMap),
    );
  }

  void _applySubscription(SubscriptionInfo? subscriptionInfo) {
    _subscription = subscriptionInfo;
    _maxMenus = resolveMaxMenus(subscriptionInfo);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final locale = ref.read(localeProvider);
    try {
      final menus = await ref
          .read(menusRepositoryProvider)
          .fetchMenus(locale: locale);
      final sub = await ref.read(menusRepositoryProvider).fetchSubscription();
      final subscriptionInfo = _parseSubscriptionResponse(sub);
      if (mounted) {
        setState(() {
          _menus = menus;
          _applySubscription(subscriptionInfo);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  void _showNoticeIfPending() {
    final message = ref.read(menusListNoticeProvider);
    if (message == null || message.isEmpty || !mounted) return;
    ref.read(menusListNoticeProvider.notifier).clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      EnsmenuNotification.info(context, message);
    });
  }

  Future<void> _toggleActive(MenuModel menu) async {
    final locale = ref.read(localeProvider);
    final activeCount = _menus.where((m) => m.isActive).length;
    // Activate uses active-menu count vs effectiveMaxMenus (web parity).
    if (!menu.isActive && activeCount >= _maxMenus) {
      if (isProSubscription(_subscription)) {
        openMenusListExtraMenus(context, menu.id);
        return;
      }
      await FreePlanSwitchMenuDialog.show(
        context,
        targetMenu: menu,
        locale: locale,
        onConfirm: () => _confirmSwitchMenu(menu),
        onUpgrade: () => openMenusListUpgrade(context, menu.id),
      );
      return;
    }
    await _applyMenuActiveToggle(menu, activate: !menu.isActive);
  }

  Future<void> _applyMenuActiveToggle(
    MenuModel menu, {
    required bool activate,
  }) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    setState(() => _togglingMenuId = menu.id);
    try {
      await ref.read(menusRepositoryProvider).updateMenu(menu.id, {
        'isActive': activate,
      });
      await _load();
      if (mounted) {
        EnsmenuNotification.success(context, s.t('toggleSuccess'));
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _togglingMenuId = null);
    }
  }

  Future<void> _confirmSwitchMenu(MenuModel target) async {
    if (_togglingMenuId != null) return;

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final repo = ref.read(menusRepositoryProvider);

    // Snapshot server-confirmed active flags before any mutation.
    final previousActiveById = <int, bool>{
      for (final menu in _menus) menu.id: menu.isActive,
    };
    final otherActive = _menus
        .where((m) => m.isActive && m.id != target.id)
        .toList();

    setState(() => _togglingMenuId = target.id);

    final deactivatedIds = <int>[];
    var activatedTarget = false;

    try {
      for (final menu in otherActive) {
        await repo.updateMenu(menu.id, {'isActive': false});
        deactivatedIds.add(menu.id);
      }
      await repo.updateMenu(target.id, {'isActive': true});
      activatedTarget = true;

      await _reloadMenusAfterSwitch();
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('toggleSuccess'));
    } catch (e) {
      // Stop further updates and restore the pre-switch active set when possible.
      try {
        if (activatedTarget && previousActiveById[target.id] != true) {
          await repo.updateMenu(target.id, {'isActive': false});
        }
        for (final id in deactivatedIds) {
          if (previousActiveById[id] == true) {
            await repo.updateMenu(id, {'isActive': true});
          }
        }
      } catch (_) {
        // Best-effort rollback; final list comes from the server refetch below.
      }

      await _reloadMenusAfterSwitch();
      if (!mounted) return;
      EnsmenuNotification.error(context, e.toString());
      rethrow;
    } finally {
      if (mounted) setState(() => _togglingMenuId = null);
    }
  }

  /// Refetch menus without flashing the full-page loader (switch already shows busy UI).
  Future<void> _reloadMenusAfterSwitch() async {
    final locale = ref.read(localeProvider);
    try {
      final menus = await ref
          .read(menusRepositoryProvider)
          .fetchMenus(locale: locale);
      final sub = await ref.read(menusRepositoryProvider).fetchSubscription();
      final subscriptionInfo = _parseSubscriptionResponse(sub);
      if (!mounted) return;
      setState(() {
        _menus = menus;
        _applySubscription(subscriptionInfo);
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  /// Create/copy gate: total menus vs effectiveMaxMenus (web parity).
  Future<void> _handleTotalMenuQuotaReached({int? menuIdForNav}) async {
    final locale = ref.read(localeProvider);
    final firstMenuId =
        menuIdForNav ?? (_menus.isNotEmpty ? _menus.first.id : null);
    if (isProSubscription(_subscription)) {
      openMenusListExtraMenus(context, firstMenuId);
      return;
    }
    await MenuLimitReachedDialog.show(
      context,
      locale: locale,
      subscription: _subscription,
      currentCount: _menus.length,
      maxMenus: _maxMenus,
      onUpgrade: () => openMenusListUpgrade(context, firstMenuId),
    );
  }

  Future<void> _deleteMenu(MenuModel menu) async {
    final locale = ref.read(localeProvider);
    await deleteMenuAndReturnToList(
      context: context,
      ref: ref,
      menuId: menu.id,
      menuName: menu.localizedName(locale),
      locale: locale,
      navigateToList: false,
    );
    await _load();
    _showNoticeIfPending();
  }

  Future<void> _openCreate() async {
    if (_menus.length >= _maxMenus) {
      await _handleTotalMenuQuotaReached();
      return;
    }
    await context.push('/menus/create');
    _load();
  }

  bool _isMenuGroupsProLocked() {
    return isFreePlanUser(_subscription);
  }

  Future<void> _ensureProForGroups() async {
    if (!_isMenuGroupsProLocked()) return;
    final firstMenuId = _menus.isNotEmpty ? _menus.first.id : null;
    if (firstMenuId == null) return;
    navigateToProSubscription(context, menuId: firstMenuId);
  }

  Future<void> _openCreateGroup() async {
    if (_menus.length < 2) return;
    if (_isMenuGroupsProLocked()) {
      await _ensureProForGroups();
      return;
    }
    final locale = ref.read(localeProvider);
    final created = await showCreateMenuGroupSheet(
      context,
      menus: _menus,
      locale: locale,
    );
    if (created == true) await _load();
  }

  Future<void> _openManageGroup(MenuGroupSummary group) async {
    if (_isMenuGroupsProLocked()) {
      await _ensureProForGroups();
      return;
    }
    final locale = ref.read(localeProvider);
    final saved = await showManageMenuGroupSheet(
      context,
      group: group,
      menus: _menus,
      locale: locale,
    );
    if (saved == true) await _load();
  }

  Future<void> _openAddToGroup(MenuModel menu) async {
    if (_isMenuGroupsProLocked()) {
      await _ensureProForGroups();
      return;
    }
    final groups = extractMenuGroupsFromMenus(_menus);
    if (groups.isEmpty) return;
    final locale = ref.read(localeProvider);
    final added = await showAddMenuToGroupSheet(
      context,
      menu: menu,
      groups: groups,
      locale: locale,
    );
    if (added == true) await _load();
  }

  Future<void> _openRemoveFromGroup(MenuModel menu) async {
    if (_isMenuGroupsProLocked()) {
      await _ensureProForGroups();
      return;
    }
    final locale = ref.read(localeProvider);
    final removed = await showRemoveMenuFromGroupSheet(
      context,
      menu: menu,
      menus: _menus,
      locale: locale,
    );
    if (removed == true) await _load();
  }

  Widget _buildBody(AppStrings s) {
    if (_loading) {
      return EnsmenuLoadingScreen(message: s.t('loadingMenus'), compact: true);
    }

    if (_error != null) {
      return _MenusErrorState(
        message: s.t('menusLoadError'),
        detail: _error!,
        retryLabel: s.t('retry'),
        onRetry: _load,
      );
    }

    if (_menus.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        color: AppColors.accentPurple,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: catalogContentPadding(context, hasFab: false),
          children: [
            const SizedBox(height: AppSpacing.xs),
            MenusPlanStatusBanner(
              subscription: _subscription,
              menuCount: 0,
              maxMenus: _maxMenus,
              s: s,
            ),
            const SizedBox(height: AppSpacing.lg),
            const EmailVerificationBanner(),
            _MenusEmptyState(
              title: s.t('noMenus'),
              subtitle: s.t('noMenusSubtitle'),
              actionLabel: s.t('createFirstMenu'),
              onAction: _openCreate,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accentPurple,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: catalogContentPadding(context, hasFab: false),
        children: [
          const SizedBox(height: AppSpacing.xs),
          MenusPlanStatusBanner(
            subscription: _subscription,
            menuCount: _menus.length,
            maxMenus: _maxMenus,
            s: s,
            onUpgrade: isFreePlanUser(_subscription) && _menus.isNotEmpty
                ? () => openMenusListUpgrade(context, _menus.first.id)
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          // Collapses to nothing once the address is verified, and carries its
          // own bottom margin while visible.
          const EmailVerificationBanner(),
          _buildManagementSection(context, s),
          const SizedBox(height: AppSpacing.lg),
          _buildMenusSectionHeader(context, s),
          const SizedBox(height: AppSpacing.md),
          _buildMenusSection(context, s),
          const SizedBox(height: 72),
        ],
      ),
    );
  }

  Future<void> _copyMenu(MenuModel menu) async {
    if (_menus.length >= _maxMenus) {
      await _handleTotalMenuQuotaReached(menuIdForNav: menu.id);
      return;
    }
    final copied = await showCopyMenuSheet(context, ref, source: menu);
    if (copied == true) await _load();
  }

  Widget _buildMenuCard(MenuModel menu, AppStrings s) {
    final previewUrl = PublicMenuUrls.forMenu(
      slug: menu.slug,
      menuId: menu.id,
    ).linkUrl;
    final isToggling = _togglingMenuId == menu.id;
    final groupMeta = resolveMenuGroupMeta(menu);
    final existingGroups = extractMenuGroupsFromMenus(_menus);
    final canAddToGroup = !groupMeta.inGroup && existingGroups.isNotEmpty;

    return OwnerMenuCard(
      menu: menu,
      locale: ref.watch(localeProvider),
      activeLabel: s.t('active'),
      pausedLabel: s.t('paused'),
      manageLabel: s.t('manageMenu'),
      previewLabel: s.t('preview'),
      createdAtLabel: s.t('createdAt'),
      updatedAtLabel: s.t('updatedAt'),
      isToggling: isToggling,
      isBusy: _togglingMenuId != null,
      onManage: () => context.push('/menus/${menu.id}'),
      onPreview: previewUrl.isNotEmpty
          ? () => launchUrl(
              Uri.parse(previewUrl),
              mode: LaunchMode.externalApplication,
            )
          : () {},
      onToggle: () => _toggleActive(menu),
      onDelete: () => _deleteMenu(menu),
      onCopy: () => _copyMenu(menu),
      inboxBadgeLabel: groupMeta.isInbox ? s.t('menuGroupInboxBadge') : null,
      addToGroupLabel: canAddToGroup ? s.t('menuGroupAddToGroup') : null,
      onAddToGroup: canAddToGroup ? () => _openAddToGroup(menu) : null,
      removeFromGroupLabel: groupMeta.inGroup
          ? s.t('menuGroupRemoveFromGroup')
          : null,
      onRemoveFromGroup: groupMeta.inGroup
          ? () => _openRemoveFromGroup(menu)
          : null,
    );
  }

  Widget _buildMenusSectionHeader(BuildContext context, AppStrings s) {
    return Row(
      children: [
        Expanded(
          child: Text(s.t('yourMenus'), style: menusSectionLabel(context)),
        ),
        if (_menus.length >= 2) ...[
          const SizedBox(width: AppSpacing.sm),
          _TonalActionButton(
            icon: Icons.hub_outlined,
            label: s.t('menuGroupCreate'),
            onTap: _openCreateGroup,
          ),
        ],
      ],
    );
  }

  Widget _buildMenusSection(BuildContext context, AppStrings s) {
    final displayGroups = buildMenuDisplayGroups(_menus);
    final columns = menuListCrossAxisCount(context);
    final blocks = <Widget>[];
    final standaloneRun = <MenuModel>[];

    // Consecutive standalone menus share a tile block so wide layouts place
    // them side by side instead of leaving a half-empty row per menu.
    void flushStandaloneRun() {
      if (standaloneRun.isEmpty) return;
      blocks.add(_buildMenuTiles(List.of(standaloneRun), s, columns));
      standaloneRun.clear();
    }

    for (final group in displayGroups) {
      switch (group) {
        case NamedMenuDisplayGroup(
          :final groupId,
          :final groupName,
          :final menus,
        ):
          flushStandaloneRun();
          blocks.add(
            MenuGroupSection(
              groupName: groupName,
              memberCountLabel: s
                  .t('menuGroupMemberCount')
                  .replaceAll('{count}', '${menus.length}'),
              manageLabel: s.t('menuGroupManage'),
              onManage: () => _openManageGroup(
                MenuGroupSummary(
                  id: groupId,
                  name: groupName,
                  menuIds: menus.map((m) => m.id).toList(),
                ),
              ),
              children: [_buildMenuTiles(menus, s, columns)],
            ),
          );
        case StandaloneMenuDisplay(:final menu):
          standaloneRun.add(menu);
      }
    }
    flushStandaloneRun();

    return Column(
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          blocks[i],
        ],
      ],
    );
  }

  /// Menu cards as a single column on phones, or equal-height rows on wider
  /// layouts — matching heights per row keeps the grid tidy without forcing a
  /// fixed cell height that either clips tall cards or pads short ones.
  Widget _buildMenuTiles(List<MenuModel> menus, AppStrings s, int columns) {
    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < menus.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            _buildMenuCard(menus[i], s),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (var start = 0; start < menus.length; start += columns) {
      final slice = menus.skip(start).take(columns).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: column < slice.length
                      ? _buildMenuCard(slice[column], s)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          rows[i],
        ],
      ],
    );
  }

  /// Account-level team management, kept next to the menus it applies to.
  ///
  /// Both destinations are account-wide (`/staff`, `/staff/roles`), so the Pro
  /// gate can point at any owned menu's subscription screen.
  Widget _buildManagementSection(BuildContext context, AppStrings s) {
    final locked = isProFeatureLocked(_subscription, ProFeatureKey.staff);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.t('moreSectionMenuManagement'),
          style: menusSectionLabel(context),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: menusHomeCard(),
          child: Column(
            children: [
              _ManagementRow(
                icon: Icons.badge_outlined,
                label: s.t('staffTab'),
                locked: locked,
                onTap: () => _openStaffRoute('/staff'),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 62),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.border.withValues(alpha: 0.7),
                ),
              ),
              _ManagementRow(
                icon: Icons.admin_panel_settings_outlined,
                label: s.t('staffRolesTitle'),
                locked: locked,
                onTap: () => _openStaffRoute('/staff/roles'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openStaffRoute(String route) {
    if (isProFeatureLocked(_subscription, ProFeatureKey.staff)) {
      openMenusListUpgrade(context, _menus.isNotEmpty ? _menus.first.id : null);
      return;
    }
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isLoggingOut = ref.watch(
      authControllerProvider.select((auth) => auth.isLoggingOut),
    );

    ref.listen<int>(menusListRefreshProvider, (prev, next) {
      if ((prev ?? 0) < next) {
        _load();
      }
    });

    ref.listen<String?>(menusListNoticeProvider, (prev, next) {
      if (next != null && next.isNotEmpty) {
        _showNoticeIfPending();
      }
    });

    return OwnerScaffold(
      title: s.t('menus'),
      // Hero in the body already names the page; the bar title only competed
      // with the create action and the notification badge on narrow phones.
      showTitle: false,
      actions: [
        if (_error == null)
          AppBarAddAction(label: s.t('createNewMenu'), onPressed: _openCreate),
        const NotificationsBellAction(),
        // Account orders stay in an overflow so the bar still fits on narrow
        // phones alongside the create action and the badge. Staff lives in the
        // body instead, so it is not repeated here.
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) => context.push('/$value'),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'orders',
              child: _MenuAction(
                icon: Icons.receipt_long_outlined,
                label: s.t('accountOrdersTitle'),
              ),
            ),
          ],
        ),
        IconButton(
          onPressed: isLoggingOut
              ? null
              : () => performOwnerLogout(ref, context: context),
          icon: const Icon(Icons.logout_rounded),
          tooltip: s.t('logout'),
        ),
      ],
      body: _buildBody(s),
    );
  }
}

class _MenuAction extends StatelessWidget {
  const _MenuAction({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 12),
        Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _ManagementRow extends StatelessWidget {
  const _ManagementRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.locked = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: AppColors.softPurple,
        highlightColor: AppColors.softPurple.withValues(alpha: 0.6),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 12, 13),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.softPurple,
                  borderRadius: BorderRadius.circular(MenusHomeRadii.control),
                  border: Border.all(
                    color: AppColors.accentPurple.withValues(alpha: 0.14),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: locked
                      ? AppColors.accentPurple.withValues(alpha: 0.55)
                      : AppColors.accentPurple,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: locked
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (locked) ...[
                const _MenusProBadge(),
                const SizedBox(width: AppSpacing.xs),
              ],
              menusForwardChevronIcon(
                context,
                size: 20,
                color: AppColors.textSubtle.withValues(
                  alpha: locked ? 0.5 : 0.85,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenusProBadge extends StatelessWidget {
  const _MenusProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.32)),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFFB45309),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Compact tonal action used beside a section label.
class _TonalActionButton extends StatelessWidget {
  const _TonalActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.pill);

    return Material(
      color: AppColors.softPurple,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: AppColors.accentPurple.withValues(alpha: 0.12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: AppColors.accentPurple.withValues(alpha: 0.22),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: AppColors.accentPurple),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentPurple,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width gradient call to action for the empty and error states.
class _MenusPrimaryAction extends StatelessWidget {
  const _MenusPrimaryAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.thumb);

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: Colors.white.withValues(alpha: 0.16),
        highlightColor: Colors.white.withValues(alpha: 0.1),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: MenusHomeGradients.action,
            boxShadow: MenusHomeShadows.primaryButton,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenusEmptyState extends StatelessWidget {
  const _MenusEmptyState({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.softPurple, Color(0xFFEDE9FE)],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: AppColors.accentPurple.withValues(alpha: 0.14),
              ),
            ),
            child: Icon(
              Icons.storefront_rounded,
              size: 46,
              color: AppColors.accentPurple.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 13.5,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _MenusPrimaryAction(
            icon: Icons.add_rounded,
            label: actionLabel,
            onTap: onAction,
          ),
        ],
      ),
    );
  }
}

class _MenusErrorState extends StatelessWidget {
  const _MenusErrorState({
    required this.message,
    required this.detail,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String detail;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.16),
                ),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 34,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                detail,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _MenusPrimaryAction(
              icon: Icons.refresh_rounded,
              label: retryLabel,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
