import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../core/storage/menu_health_storage.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/qr_actions.dart';
import '../../../core/utils/qr_center_logo.dart';
import '../../../core/utils/qr_download.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/menus/widgets/menu_share_widgets.dart';
import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';

class MenuShareScreen extends ConsumerStatefulWidget {
  const MenuShareScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuShareScreen> createState() => _MenuShareScreenState();
}

class _MenuShareScreenState extends ConsumerState<MenuShareScreen> {
  PublicMenuUrls _urls = const PublicMenuUrls(
    resolvedSlug: '',
    linkUrl: '',
    linkDisplayUrl: '',
    qrUrl: '',
  );
  String? _logo;
  String? _menuName;
  int _qrScans = 0;
  bool _loading = true;
  String? _error;
  bool _exporting = false;

  static const _pagePadding = EdgeInsets.symmetric(horizontal: SubSpacing.md);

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
      final detail = await ref
          .read(menusRepositoryProvider)
          .fetchMenuDetail(widget.menuId);
      if (!mounted) return;
      setState(() {
        _urls = PublicMenuUrls.forMenu(
          slug: detail.menu.slug,
          menuId: detail.menu.id,
        );
        _logo = detail.menu.logo;
        _menuName = detail.menu.nameAr.isNotEmpty
            ? detail.menu.nameAr
            : detail.menu.nameEn;
        _qrScans = detail.qrScans;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  String? get _qrCenterLogoUrl {
    return resolveQrCenterLogoUrl(
      isFreePlan: isFreePlanUser(
        ref.read(authControllerProvider).user?.subscription,
      ),
      menuLogoPath: _logo,
    );
  }

  Future<void> _downloadQr(AppStrings s) async {
    if (!_urls.hasUrls || _exporting) return;

    setState(() => _exporting = true);
    try {
      final file = await writeQrPngFile(
        data: _urls.qrUrl,
        fileName: _urls.menuQrFileName,
        centerLogoUrl: _qrCenterLogoUrl,
      );
      if (file == null || !mounted) return;

      await shareQrPngFile(
        file,
        text: _urls.qrUrl,
        subject: _menuName,
      );

      final storage = await MenuHealthStorage.create();
      await storage.markQrDownloaded(widget.menuId);
      refreshMenuOwnerData(ref, widget.menuId);

      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('qrDownloaded'));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: NestedScreenAppBar(
          backgroundColor: AppColors.pageBackground,
          title: Text(
            s.t('downloadQrTitle'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          fallbackRoute: '/menus/${widget.menuId}/more',
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: SubSpacing.xs),
              child: LocaleToggle(compact: true),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: _pagePadding.copyWith(
                  top: SubSpacing.xs,
                  bottom: SubSpacing.xl,
                ),
                sliver: SliverToBoxAdapter(child: _buildBody(context, s: s)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, {required AppStrings s}) {
    if (_loading) {
      return ShareLoadingHero(label: s.t('loadingSettings'));
    }

    if (_error != null) {
      return ShareErrorPanel(
        title: s.t('downloadQrLoadFailed'),
        message: _error!,
        retryLabel: s.t('retry'),
        onRetry: _load,
      );
    }

    if (!_urls.hasUrls) {
      return ShareErrorPanel(
        title: s.t('downloadQrLoadFailed'),
        message: s.t('downloadQrMissingSlug'),
        retryLabel: s.t('retry'),
        onRetry: _load,
      );
    }

    final menuTitle = _menuName?.trim().isNotEmpty == true
        ? _menuName!.trim()
        : s.t('menuHub');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShareHeroQrCard(
          menuName: menuTitle,
          qrUrl: _urls.qrUrl,
          qrScans: _qrScans,
          centerLogoUrl: _qrCenterLogoUrl,
          scanLabel: s.t('qrScanCount'),
          poweredByLabel: s.t('qrPoweredBy'),
        ),
        const SizedBox(height: SubSpacing.md),
        ShareSectionHeader(title: s.t('quickActionsTitle')),
        ShareActionGrid(
          actions: [
            ShareActionItem(
              icon: Icons.link_rounded,
              label: s.t('copyLink'),
              enabled: _urls.linkUrl.isNotEmpty,
              onTap: _urls.linkUrl.isEmpty
                  ? null
                  : () => copyMenuLink(
                        context,
                        _urls.linkUrl,
                        s.t('linkCopied'),
                      ),
            ),
            ShareActionItem(
              icon: Icons.ios_share_rounded,
              label: s.t('shareLink'),
              enabled: _urls.linkUrl.isNotEmpty,
              onTap: _urls.linkUrl.isEmpty
                  ? null
                  : () => shareMenuLink(_urls.linkUrl, subject: _menuName),
            ),
            ShareActionItem(
              icon: Icons.download_rounded,
              label: s.t('downloadQrImage'),
              enabled: _urls.qrUrl.isNotEmpty,
              loading: _exporting,
              onTap: _urls.qrUrl.isEmpty ? null : () => _downloadQr(s),
            ),
            ShareActionItem(
              icon: Icons.open_in_new_rounded,
              label: s.t('preview'),
              enabled: _urls.linkUrl.isNotEmpty,
              onTap: _urls.linkUrl.isEmpty
                  ? null
                  : () => openPublicMenuUrl(context, _urls.linkUrl),
            ),
          ],
        ),
        const SizedBox(height: SubSpacing.md),
        ShareSectionHeader(title: s.t('shareLinksSection')),
        ShareLinkCopyCard(
          label: s.t('publicMenuLinkLabel'),
          value: _urls.linkDisplayUrl,
          copyLabel: s.t('copyLink'),
          copiedMessage: s.t('linkCopied'),
          copyValue: _urls.linkUrl,
        ),
        if (_urls.linkDisplayUrl.isNotEmpty) ...[
          const SizedBox(height: SubSpacing.xs),
          ShareTipsCard(message: s.t('publicMenuUrlBioHint')),
        ],
        const SizedBox(height: SubSpacing.xs),
        ShareLinkCopyCard(
          label: s.t('qrLinkLabel'),
          value: _urls.qrUrl,
          copyLabel: s.t('copyLink'),
          copiedMessage: s.t('linkCopied'),
        ),
        const SizedBox(height: SubSpacing.md),
        ShareTipsCard(message: s.t('downloadQrSubtitle')),
      ],
    );
  }
}
