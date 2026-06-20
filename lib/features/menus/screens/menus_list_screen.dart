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
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/catalog_page_ui.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_menu_card.dart';
import '../../../shared/widgets/owner_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../providers/menus_list_providers.dart';
import '../utils/menu_delete_flow.dart';
import '../widgets/free_plan_switch_menu_dialog.dart';
import '../widgets/menu_limit_reached_dialog.dart';
import '../widgets/menus_plan_status_banner.dart';

class MenusListScreen extends ConsumerStatefulWidget {
  const MenusListScreen({super.key});

  @override
  ConsumerState<MenusListScreen> createState() => _MenusListScreenState();
}

class _MenusListScreenState extends ConsumerState<MenusListScreen> {
  List<MenuModel> _menus = [];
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final locale = ref.read(localeProvider);
    try {
      final menus =
          await ref.read(menusRepositoryProvider).fetchMenus(locale: locale);
      final sub = await ref.read(menusRepositoryProvider).fetchSubscription();
      final subscription = sub['subscription'] as Map?;
      if (mounted) {
        setState(() {
          _menus = menus;
          _maxMenus = (subscription?['maxMenus'] as num?)?.toInt() ?? 1;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    });
  }

  Future<void> _toggleActive(MenuModel menu) async {
    final locale = ref.read(localeProvider);
    final activeCount = _menus.where((m) => m.isActive).length;
    if (!menu.isActive && activeCount >= _maxMenus) {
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('toggleSuccess'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingMenuId = null);
    }
  }

  Future<void> _confirmSwitchMenu(MenuModel target) async {
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final otherActive =
        _menus.where((m) => m.isActive && m.id != target.id).toList();

    try {
      for (final menu in otherActive) {
        await ref.read(menusRepositoryProvider).updateMenu(menu.id, {
          'isActive': false,
        });
      }
      await ref.read(menusRepositoryProvider).updateMenu(target.id, {
        'isActive': true,
      });
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('toggleSuccess'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
      rethrow;
    }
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
    final locale = ref.read(localeProvider);
    if (_menus.length >= _maxMenus) {
      final subscription = ref.read(authControllerProvider).user?.subscription;
      final firstMenuId = _menus.isNotEmpty ? _menus.first.id : null;
      await MenuLimitReachedDialog.show(
        context,
        locale: locale,
        subscription: subscription,
        currentCount: _menus.length,
        maxMenus: _maxMenus,
        onUpgrade: () => openMenusListUpgrade(context, firstMenuId),
      );
      return;
    }
    await context.push('/menus/create');
    _load();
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
      final subscription = ref.watch(authControllerProvider).user?.subscription;
      return RefreshIndicator(
        onRefresh: _load,
        color: AppColors.accentPurple,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: catalogContentPadding(context, hasFab: false),
          children: [
            _buildHeader(s),
            const SizedBox(height: AppSpacing.md),
            MenusPlanStatusBanner(
              subscription: subscription,
              menuCount: 0,
              maxMenus: _maxMenus,
              s: s,
            ),
            const SizedBox(height: AppSpacing.xl),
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

    final subscription = ref.watch(authControllerProvider).user?.subscription;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accentPurple,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: catalogContentPadding(context, hasFab: false),
        children: [
          _buildHeader(s),
          const SizedBox(height: AppSpacing.md),
          MenusPlanStatusBanner(
            subscription: subscription,
            menuCount: _menus.length,
            maxMenus: _maxMenus,
            s: s,
            onUpgrade: isFreePlanUser(subscription) && _menus.isNotEmpty
                ? () => openMenusListUpgrade(context, _menus.first.id)
                : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            s.t('yourMenus'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSubtle,
                  letterSpacing: 0.2,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _buildMenusSection(context, s),
          const SizedBox(height: 72),
        ],
      ),
    );
  }

  Widget _buildMenuCard(MenuModel menu, AppStrings s) {
    final previewUrl = buildPublicMenuLinkUrl(menu.slug);
    final isToggling = _togglingMenuId == menu.id;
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
    );
  }

  Widget _buildMenusSection(BuildContext context, AppStrings s) {
    final columns = menuListCrossAxisCount(context);
    if (columns <= 1) {
      return Column(
        children: List.generate(_menus.length, (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index < _menus.length - 1 ? AppSpacing.sm + 2 : 0,
            ),
            child: _buildMenuCard(_menus[index], s),
          );
        }),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
        childAspectRatio: columns >= 3 ? 0.72 : 0.78,
      ),
      itemCount: _menus.length,
      itemBuilder: (context, index) => _buildMenuCard(_menus[index], s),
    );
  }

  Widget _buildHeader(AppStrings s) {
    return DashboardPageHeader(
      title: s.t('menus'),
      subtitle: s.t('menusSubtitle'),
      showTitle: true,
      showPrimaryAction: false,
    );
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
      actions: [
        if (_error == null)
          AppBarAddAction(
            label: s.t('createNewMenu'),
            onPressed: _openCreate,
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
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: AppColors.softPurple,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.storefront_outlined,
              size: 52,
              color: AppColors.accentPurple.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_circle_outline_rounded),
            label: Text(actionLabel),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentPurple,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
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
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              detail,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
