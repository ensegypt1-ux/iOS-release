import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_error_utils.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/auth_user.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart' show navigateToProSubscription;
import '../../../shared/widgets/mobile_floating_add_button.dart' show AppBarAddAction;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../data/ads_repository.dart';
import '../widgets/ad_compact_card.dart';
import '../widgets/ad_form_sheet.dart';

class MenuAdvertisementsScreen extends ConsumerStatefulWidget {
  const MenuAdvertisementsScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuAdvertisementsScreen> createState() =>
      _MenuAdvertisementsScreenState();
}

class _MenuAdvertisementsScreenState
    extends ConsumerState<MenuAdvertisementsScreen> {
  List<MenuAd> _ads = [];
  bool _loading = true;
  String? _error;

  SubscriptionInfo? get _subscription =>
      ref.read(authControllerProvider).user?.subscription;

  int get _maxAds => resolveMaxAdsPerMenu(_subscription) ?? 0;

  bool get _unlimitedAds => resolveMaxAdsPerMenu(_subscription) == null;

  bool get _atAdsLimit =>
      !canCreateAdvertisement(_subscription, currentCount: _ads.length);

  /// Set when the API answers 403 `PRO_REQUIRED`/`PLAN_CAPABILITY_REQUIRED`,
  /// so a stale local capability still ends up on the locked screen.
  bool _capabilityDenied = false;

  bool get _isLocked =>
      _capabilityDenied ||
      isProFeatureLocked(_subscription, ProFeatureKey.advertisements);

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
      final result = await ref
          .read(adsRepositoryProvider)
          .fetchAds(menuId: widget.menuId);
      if (!mounted) return;
      setState(() {
        _ads = result.ads;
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

  Future<void> _openForm([MenuAd? ad]) async {
    if (ad == null && _atAdsLimit) {
      navigateToProSubscription(context, menuId: widget.menuId);
      return;
    }
    final saved = await showAdFormSheet(context, ref, menuId: widget.menuId, ad: ad);
    if (saved == true) await _load();
  }

  Future<void> _confirmDelete(MenuAd ad) async {
    final s = AppStrings(ref.read(localeProvider));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('deleteAdTitle')),
        content: Text(s.t('deleteAdMessage')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(adsRepositoryProvider).deleteAd(
          widget.menuId,
          ad.id,
          entityName: ad.localizedTitle(ref.read(localeProvider)),
        );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';

    if (_isLocked) {
      return OwnerTabScaffold(
        menuId: widget.menuId,
        title: s.t('adsTitle'),
        fallbackRoute: '/menus/${widget.menuId}/more',
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.campaign_outlined, size: 48),
                const SizedBox(height: 12),
                Text(
                  s.t(proFeatureL10nKey(ProFeatureKey.advertisements)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () =>
                      navigateToProSubscription(context, menuId: widget.menuId),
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
      title: s.t('adsTitle'),
      fallbackRoute: '/menus/${widget.menuId}/more',
      onRefresh: _load,
      additionalAppBarActions: [
        AppBarAddAction(
          label: s.t('addAd'),
          onPressed: () => _openForm(),
        ),
      ],
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: Text(s.t('retry'))),
                    ],
                  ),
                )
              : ListView(
                  padding: shellTabContentPadding(context),
                  children: [
                    if (!_unlimitedAds) ...[
                      _AdsLimitBanner(
                        s: s,
                        used: _ads.length,
                        max: _maxAds,
                        atLimit: _atAdsLimit,
                        onUpgrade: () => navigateToProSubscription(
                          context,
                          menuId: widget.menuId,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (_ads.isEmpty)
                      AdsEmptyState(
                        message: s.t('noAds'),
                      )
                    else
                      responsiveCatalogList(
                        context: context,
                        itemCount: _ads.length,
                        mainAxisExtent: isTabletLayout(context)
                            ? adCardGridMainExtent(context)
                            : null,
                        itemBuilder: (context, index) {
                          final ad = _ads[index];
                          final title = isRtl ? ad.titleAr : ad.title;
                          return AdCompactCard(
                            ad: ad,
                            title: title.isNotEmpty ? title : s.t('newAdTitle'),
                            s: s,
                            onEdit: () => _openForm(ad),
                            onDelete: () => _confirmDelete(ad),
                          );
                        },
                      ),
                  ],
                ),
    );
  }
}

class _AdsLimitBanner extends StatelessWidget {
  const _AdsLimitBanner({
    required this.s,
    required this.used,
    required this.max,
    required this.atLimit,
    required this.onUpgrade,
  });

  final AppStrings s;
  final int used;
  final int max;
  final bool atLimit;
  final VoidCallback onUpgrade;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: atLimit
            ? AppColors.error.withValues(alpha: 0.06)
            : AppColors.softPurple,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: atLimit
              ? AppColors.error.withValues(alpha: 0.25)
              : AppColors.accentPurple.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            atLimit ? Icons.lock_outline_rounded : Icons.campaign_outlined,
            size: 20,
            color: atLimit ? AppColors.error : AppColors.accentPurple,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              s
                  .t(
                    atLimit ? 'adsLimitReachedMessage' : 'adsLimitUsageMessage',
                  )
                  .replaceAll('{used}', '$used')
                  .replaceAll('{max}', '$max'),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: onUpgrade,
            child: Text(s.t('proUpgradeTitle')),
          ),
        ],
      ),
    );
  }
}
