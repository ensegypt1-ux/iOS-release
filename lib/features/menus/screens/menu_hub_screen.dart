import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/qr_actions.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/menus/data/activity_repository.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/dashboard/home_dashboard_widgets.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart' show navigateToProSubscription;
import '../widgets/menu_health_hub_card.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/responsive_content.dart';

class MenuHubScreen extends ConsumerStatefulWidget {
  const MenuHubScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuHubScreen> createState() => _MenuHubScreenState();
}

class _MenuHubScreenState extends ConsumerState<MenuHubScreen> {
  MenuDetailResponse? _detail;
  List<MenuActivityEntry> _activity = [];
  bool _loading = true;
  bool _activityLoading = true;
  String? _activityError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _activityLoading = true;
      _activityError = null;
    });
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    final isFree = isFreePlanUser(
      ref.read(authControllerProvider).user?.subscription,
    );

    try {
      final detail =
          await ref.read(menusRepositoryProvider).fetchMenuDetail(widget.menuId);
      if (mounted) {
        setState(() {
          _detail = detail;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }

    try {
      final activity = await ref
          .read(activityRepositoryProvider)
          .fetchAggregatedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            limit: 5,
            includeProSources: !isFree,
          );
      if (mounted) {
        setState(() {
          _activity = activity.entries;
          _activityLoading = false;
          _activityError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _activity = [];
          _activityLoading = false;
          _activityError = s.t('activityLoadFailed');
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.t('activityLoadFailed'))),
        );
      }
    }
  }

  bool get _isFreePlan =>
      isFreePlanUser(ref.read(authControllerProvider).user?.subscription);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    ref.listen<Map<int, int>>(menuCatalogRefreshProvider, (prev, next) {
      final prevV = prev?[widget.menuId] ?? 0;
      final nextV = next[widget.menuId] ?? 0;
      if (nextV > prevV) {
        _load();
      }
    });

    final menu = _detail?.menu;
    final linkUrl = menu != null ? buildPublicMenuLinkUrl(menu.slug) : '';
    final qrUrl = menu != null ? buildPublicMenuQrUrl(menu.slug) : '';
    final centerLogo = canUseCustomQrLogo(
              ref.read(authControllerProvider).user?.subscription,
            ) &&
            menu?.logo != null &&
            menu!.logo!.isNotEmpty
        ? menu.logo
        : null;

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: menu?.localizedName(locale) ?? s.t('menuHub'),
      fallbackRoute: '/menus',
      onRefresh: _load,
      body: ListView(
        padding: shellTabContentPadding(context),
        children: [
          if (_loading || menu == null) ...[
            const DashboardHomeSkeleton(),
            const SizedBox(height: DashboardSpacing.section),
            MenuHealthHubCard(menuId: widget.menuId),
          ] else
            ResponsiveDashboardColumns(
              primary: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashboardHeroHeader(
                    restaurantName: menu.localizedName(locale),
                    subtitle: s.t('fullMenuManagement'),
                    statusLabel: menu.isActive ? s.t('active') : s.t('paused'),
                    isActive: menu.isActive,
                    logoUrl: menu.logo,
                    menuUrl: linkUrl,
                    menuTheme: menu.theme,
                    previewLabel: s.t('preview'),
                    onPreview: linkUrl.isEmpty
                        ? null
                        : () => openPublicMenuUrl(context, linkUrl),
                    onTemplatePreviewTap: () => context.push(
                      '/menus/${widget.menuId}/settings/design',
                    ),
                  ),
                  const SizedBox(height: DashboardSpacing.section),
                  MenuHealthHubCard(menuId: widget.menuId),
                  const SizedBox(height: DashboardSpacing.section),
                  DashboardSectionHeader(title: s.t('overviewTab')),
                  DashboardCompactStatGrid(
                    stats: [
                      DashboardCompactStat(
                        value: '${_detail!.categoriesCount}',
                        label: s.t('categoriesCount'),
                        icon: Icons.folder_open_rounded,
                      ),
                      DashboardCompactStat(
                        value: '${_detail!.itemsCount}',
                        label: s.t('itemsCount'),
                        icon: Icons.restaurant_rounded,
                        iconBackgroundColor: const Color(0xFFD1FAE5),
                        iconColor: const Color(0xFF059669),
                      ),
                      DashboardCompactStat(
                        value: '${_detail!.activeItemsCount}',
                        label: s.t('activeItems'),
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      DashboardCompactStat(
                        value: '${_detail!.views}',
                        label: s.t('totalViews'),
                        icon: Icons.visibility_rounded,
                        iconBackgroundColor: const Color(0xFFFEF3C7),
                        iconColor: const Color(0xFFD97706),
                      ),
                    ],
                  ),
                  const SizedBox(height: DashboardSpacing.section),
                  DashboardSectionHeader(title: s.t('quickActionsTitle')),
                  const SizedBox(height: DashboardSpacing.tight),
                  DashboardQuickLinksGrid(
                    children: [
                      DashboardQuickLinkTile(
                        title: s.t('quickPreview'),
                        subtitle: s.t('quickPreviewDescription'),
                        icon: Icons.open_in_new_rounded,
                        iconBackgroundColor: const Color(0xFFD1FAE5),
                        iconColor: const Color(0xFF059669),
                        onTap: linkUrl.isEmpty
                            ? () {}
                            : () => openPublicMenuUrl(context, linkUrl),
                      ),
                      DashboardQuickLinkTile(
                        title: s.t('quickItems'),
                        subtitle: s.t('quickItemsDescription'),
                        icon: Icons.restaurant_menu_rounded,
                        onTap: () =>
                            context.go('/menus/${widget.menuId}/items'),
                      ),
                      DashboardQuickLinkTile(
                        title: s.t('quickSettings'),
                        subtitle: s.t('quickSettingsDescription'),
                        icon: Icons.tune_rounded,
                        onTap: () =>
                            context.push('/menus/${widget.menuId}/settings'),
                      ),
                    ],
                  ),
                  if (_isFreePlan) ...[
                    const SizedBox(height: DashboardSpacing.section),
                    DashboardProTeaser(
                      title: s.t('proBannerTitle'),
                      subtitle: s.t('proBannerSubtitle'),
                      actionLabel: s.t('proBannerCta'),
                      onAction: () => navigateToProSubscription(
                        context,
                        menuId: widget.menuId,
                      ),
                    ),
                  ],
                ],
              ),
              secondary: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashboardSectionHeader(title: s.t('menuQrTitle')),
                  DashboardCompactQrCard(
                    qrUrl: qrUrl,
                    menuLinkUrl: linkUrl,
                    scanCount: _detail!.qrScans,
                    title: s.t('menuQrTitle'),
                    scanCountLabel: s.t('qrScanCount'),
                    copyLabel: s.t('copyLink'),
                    previewLabel: s.t('preview'),
                    poweredByLabel: s.t('qrPoweredBy'),
                    centerLogoUrl: centerLogo,
                    onCopy: linkUrl.isEmpty
                        ? null
                        : () => copyMenuLink(
                              context,
                              linkUrl,
                              s.t('linkCopied'),
                            ),
                    onPreview: linkUrl.isEmpty
                        ? null
                        : () => openPublicMenuUrl(context, linkUrl),
                  ),
                  const SizedBox(height: DashboardSpacing.section),
                  DashboardActivityPanel(
                    title: s.t('latestActivity'),
                    actionLabel: s.t('viewFullActivityLog'),
                    onAction: () =>
                        context.push('/menus/${widget.menuId}/activity'),
                    entries: _activity,
                    loading: _activityLoading,
                    emptyLabel: _activityError == null
                        ? s.t('noRecentActivity')
                        : s.t('activityLoadFailed'),
                    emptyHint:
                        _activityError == null ? s.t('activityHint') : '',
                    locale: locale,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}
