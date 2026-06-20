import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/qr_actions.dart';
import '../../../core/utils/qr_image_export.dart';
import '../../../core/utils/resolve_asset_url.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../core/storage/menu_health_storage.dart';
import '../menu_health/menu_owner_refresh.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../features/menus/widgets/menu_share_widgets.dart';
import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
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
  String? _slug;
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
        _slug = detail.menu.slug;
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

  bool get _canUseCustomQrLogo {
    return canUseCustomQrLogo(
      ref.read(authControllerProvider).user?.subscription,
    );
  }

  String? get _qrCenterLogoUrl {
    if (_canUseCustomQrLogo && _logo != null && _logo!.trim().isNotEmpty) {
      return resolveAssetUrl(_logo);
    }
    return kDefaultQrCenterLogoUrl;
  }

  ImageProvider? get _embeddedImageProvider {
    final url = _qrCenterLogoUrl;
    if (url == null || url.isEmpty) return null;
    return NetworkImage(url);
  }

  Future<void> _downloadOrShareQr(AppStrings s, {required bool download}) async {
    final qrUrl = _slug != null ? buildPublicMenuQrUrl(_slug!) : '';
    if (qrUrl.isEmpty || _exporting) return;

    setState(() => _exporting = true);
    try {
      final bytes = await generateQrPngBytes(
        data: qrUrl,
        centerLogoUrl: _qrCenterLogoUrl,
      );
      if (bytes == null || !mounted) return;

      final fileName = 'menu-qr-${_slug ?? widget.menuId}.png';
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (download) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png', name: fileName)],
            text: qrUrl,
            subject: _menuName,
          ),
        );
        final storage = await MenuHealthStorage.create();
        await storage.markQrDownloaded(widget.menuId);
        refreshMenuOwnerData(ref, widget.menuId);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png', name: fileName)],
            text: qrUrl,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final linkUrl = _slug != null ? buildPublicMenuLinkUrl(_slug!) : '';
    final qrUrl = _slug != null ? buildPublicMenuQrUrl(_slug!) : '';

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
                sliver: SliverToBoxAdapter(
                  child: _buildBody(
                    context,
                    s: s,
                    linkUrl: linkUrl,
                    qrUrl: qrUrl,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required AppStrings s,
    required String linkUrl,
    required String qrUrl,
  }) {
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

    if (_slug == null || _slug!.trim().isEmpty) {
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
          qrUrl: qrUrl,
          qrScans: _qrScans,
          embeddedImage: _embeddedImageProvider,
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
              enabled: linkUrl.isNotEmpty,
              onTap: linkUrl.isEmpty
                  ? null
                  : () => copyMenuLink(
                        context,
                        linkUrl,
                        s.t('linkCopied'),
                      ),
            ),
            ShareActionItem(
              icon: Icons.ios_share_rounded,
              label: s.t('shareLink'),
              enabled: linkUrl.isNotEmpty,
              onTap: linkUrl.isEmpty
                  ? null
                  : () => shareMenuLink(linkUrl, subject: _menuName),
            ),
            ShareActionItem(
              icon: Icons.download_rounded,
              label: s.t('downloadQrImage'),
              enabled: qrUrl.isNotEmpty,
              loading: _exporting,
              onTap: qrUrl.isEmpty
                  ? null
                  : () => _downloadOrShareQr(s, download: true),
            ),
            ShareActionItem(
              icon: Icons.open_in_new_rounded,
              label: s.t('preview'),
              enabled: linkUrl.isNotEmpty,
              onTap: linkUrl.isEmpty
                  ? null
                  : () => openPublicMenuUrl(context, linkUrl),
            ),
          ],
        ),
        const SizedBox(height: SubSpacing.md),
        ShareSectionHeader(title: s.t('shareLinksSection')),
        ShareLinkCopyCard(
          label: s.t('publicMenuLinkLabel'),
          value: linkUrl,
          copyLabel: s.t('copyLink'),
          copiedMessage: s.t('linkCopied'),
        ),
        const SizedBox(height: SubSpacing.xs),
        ShareLinkCopyCard(
          label: s.t('qrLinkLabel'),
          value: qrUrl,
          copyLabel: s.t('copyLink'),
          copiedMessage: s.t('linkCopied'),
        ),
        const SizedBox(height: SubSpacing.md),
        ShareTipsCard(message: s.t('downloadQrSubtitle')),
      ],
    );
  }
}
