import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/realtime/owner_realtime_providers.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/qr_actions.dart';
import '../../../core/utils/qr_center_logo.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/menus/data/activity_repository.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/dashboard/home_dashboard_widgets.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../widgets/menu_health_hub_card.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/responsive_content.dart';
import '../../../theme/app_theme.dart';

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
  bool _realtimeRefreshing = false;
  String? _activityError;
  String? _loadError;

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
      _loadError = null;
    });
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);

    try {
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
      EnsmenuNotification.error(context, e.toString());
    }

    try {
      final now = DateTime.now();
      final activity = await ref
          .read(activityRepositoryProvider)
          .fetchPagedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: 1,
            limit: 5,
            dateFrom: now.subtract(const Duration(days: 90)).toIso8601String(),
            dateTo: now.toIso8601String(),
          );
      if (!mounted) return;
      setState(() {
        _activity = activity.entries;
        _activityLoading = false;
        _activityError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _activity = [];
        _activityLoading = false;
        _activityError = s.t('activityLoadFailed');
      });
      EnsmenuNotification.error(context, s.t('activityLoadFailed'));
    }
  }

  /// Silent refetch of the recent-activity strip after a live order event.
  /// Menu details are untouched — orders never change them.
  Future<void> _refreshActivityFromRealtime() async {
    if (_activityLoading || _realtimeRefreshing) return;
    _realtimeRefreshing = true;

    try {
      final locale = ref.read(localeProvider);
      final now = DateTime.now();
      final activity = await ref
          .read(activityRepositoryProvider)
          .fetchPagedActivityLogs(
            menuId: widget.menuId,
            locale: locale,
            page: 1,
            limit: 5,
            dateFrom: now.subtract(const Duration(days: 90)).toIso8601String(),
            dateTo: now.toIso8601String(),
          );
      if (!mounted) return;
      setState(() {
        _activity = activity.entries;
        _activityError = null;
      });
    } catch (_) {
      // Keep the current strip; no toast for background refreshes.
    } finally {
      _realtimeRefreshing = false;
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

    // The hub is the screen owners keep open, so it owns the menu subscription
    // for as long as it is mounted.
    ref.watch(ownerRealtimeMenuProvider(widget.menuId));
    ref.listen<OwnerOrderSignal>(ownerOrderSignalProvider(widget.menuId), (
      previous,
      next,
    ) {
      if (previous != null && previous.epoch == next.epoch) return;
      unawaited(_refreshActivityFromRealtime());
    });

    final menu = _detail?.menu;
    final urls = menu != null
        ? PublicMenuUrls.forMenu(slug: menu.slug, menuId: menu.id)
        : const PublicMenuUrls(
            resolvedSlug: '',
            linkUrl: '',
            linkDisplayUrl: '',
            qrUrl: '',
          );
    final centerLogo = menu != null
        ? resolveQrCenterLogoUrl(
            isFreePlan: _isFreePlan,
            menuLogoPath: menu.logo,
          )
        : null;

    return OwnerTabScaffold(
      menuId: widget.menuId,
      title: menu?.localizedName(locale) ?? s.t('menuHub'),
      fallbackRoute: '/menus',
      onRefresh: _load,
      body: ListView(
        padding: shellTabContentPadding(context),
        children: [
          if (_loading && menu == null) ...[
            const DashboardHomeSkeleton(),
            const SizedBox(height: DashboardSpacing.section),
            MenuHealthHubCard(menuId: widget.menuId),
          ] else if (!_loading && menu == null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Text(
                    _loadError ?? s.t('notFoundMessage'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _load, child: Text(s.t('retry'))),
                ],
              ),
            ),
          ] else if (menu != null)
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
                    menuUrl: urls.linkDisplayUrl,
                    menuUrlHint: s.t('publicMenuUrlBioHint'),
                    previewLabel: s.t('preview'),
                    copyLabel: s.t('copyLink'),
                    onPreview: urls.linkUrl.isEmpty
                        ? null
                        : () => openPublicMenuUrl(context, urls.linkUrl),
                    onCopy: urls.linkUrl.isEmpty
                        ? null
                        : () => copyMenuLink(
                            context,
                            urls.linkUrl,
                            s.t('linkCopied'),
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
                        onTap: urls.linkUrl.isEmpty
                            ? () {}
                            : () => openPublicMenuUrl(context, urls.linkUrl),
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
                    qrUrl: urls.qrUrl,
                    menuLinkUrl: urls.linkDisplayUrl,
                    scanCount: _detail!.qrScans,
                    scanCountLabel: s.t('qrScanCount'),
                    hintText: s.t('dashboardQrCardHint'),
                    centerLogoUrl: centerLogo,
                    onOpenQrPage: urls.hasUrls
                        ? () => context.push('/menus/${widget.menuId}/share')
                        : null,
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
                    emptyHint: _activityError == null
                        ? s.t('activityHint')
                        : '',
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
