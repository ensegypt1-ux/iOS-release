import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../config/env.dart';
import 'contact_screen.dart';
import 'payment_history_screen.dart';
import '../../../features/profile/utils/contact_url_launcher.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../features/auth/utils/owner_logout.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/dashboard/pro_upgrade_dialog.dart'
    show navigateToProSubscription;
import '../../../shared/widgets/owner_tab_scaffold.dart';
import '../../../theme/app_theme.dart';
import '../widgets/menu_more_widgets.dart';

class MenuMoreScreen extends ConsumerWidget {
  const MenuMoreScreen({super.key, required this.menuId});

  final int menuId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final user = ref.watch(authControllerProvider).user;
    final isLoggingOut = ref.watch(
      authControllerProvider.select((auth) => auth.isLoggingOut),
    );
    final subscription = user?.subscription;
    final isFree = isFreePlanUser(subscription);

    void onProTap(ProFeatureKey feature, VoidCallback onUnlocked) {
      if (isProFeatureLocked(subscription, feature)) {
        navigateToProSubscription(context, menuId: menuId);
      } else {
        onUnlocked();
      }
    }

    void openSubscription() => context.push('/menus/$menuId/subscription');

    MoreRow row({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      ProFeatureKey? proFeature,
    }) {
      final locked =
          proFeature != null && isProFeatureLocked(subscription, proFeature);
      return MoreRow(
        icon: icon,
        label: label,
        locked: locked,
        showProBadge:
            proFeature != null &&
            showProBadgeForFeature(subscription, proFeature),
        onTap: proFeature != null ? () => onProTap(proFeature, onTap) : onTap,
      );
    }

    final planLabel = isFree
        ? s.t('planFree')
        : (subscription?.planName.trim().isNotEmpty == true
              ? subscription!.planName
              : s.t('planPro'));

    return OwnerTabScaffold(
      menuId: menuId,
      title: s.t('navMore'),
      backEnabled: false,
      body: ListView(
        padding: shellTabContentPadding(context),
        children: [
          if (user != null)
            MoreAccountCard(
              name: user.name,
              email: user.email,
              avatarUrl: user.profileImage,
              planLabel: planLabel,
              isPro: !isFree,
            ),
          if (user != null) const SizedBox(height: AppSpacing.sm),
          if (isFree) ...[
            MoreProBanner(
              title: s.t('proBannerTitle'),
              subtitle: s.t('proBannerSubtitle'),
              ctaLabel: s.t('proBannerCta'),
              onTap: openSubscription,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          MoreSectionGroup(
            title: s.t('moreSectionMenuManagement'),
            children: [
              row(
                icon: Icons.tune_rounded,
                label: s.t('settingsTitle'),
                onTap: () => context.push('/menus/$menuId/settings'),
              ),
              row(
                icon: Icons.palette_outlined,
                label: s.t('designTitle'),
                onTap: () => context.push('/menus/$menuId/settings/design'),
              ),
              row(
                icon: Icons.qr_code_2_outlined,
                label: s.t('downloadQrTitle'),
                onTap: () => context.push('/menus/$menuId/share'),
              ),
              row(
                icon: Icons.perm_media_outlined,
                label: s.t('mediaTitle'),
                onTap: () => context.push('/menus/$menuId/settings/media'),
              ),
              row(
                icon: Icons.delivery_dining_outlined,
                label: s.t('deliverySettingsTitle'),
                onTap: () => context.push('/menus/$menuId/settings/delivery'),
              ),
              row(
                icon: Icons.history_rounded,
                label: s.t('activityLogTab'),
                onTap: () => context.push('/menus/$menuId/activity'),
              ),
              row(
                icon: Icons.reorder_rounded,
                label: s.t('displayOrderTitle'),
                onTap: () => context.push('/menus/$menuId/display-order'),
              ),
              row(
                icon: Icons.star_outline_rounded,
                label: s.t('ratingsTitle'),
                onTap: () => context.push('/menus/$menuId/ratings'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoreSectionGroup(
            title: s.t('moreSectionGrowth'),
            children: [
              row(
                icon: Icons.bar_chart_rounded,
                label: s.t('analyticsTab'),
                onTap: () => context.push('/menus/$menuId/analytics'),
              ),
              row(
                icon: Icons.campaign_outlined,
                label: s.t('adsTitle'),
                proFeature: ProFeatureKey.advertisements,
                onTap: () => context.push('/menus/$menuId/advertisements'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoreSectionGroup(
            title: s.t('moreSectionPreviousOrders'),
            children: [
              row(
                icon: Icons.receipt_long_outlined,
                label: s.t('tableOrdersTab'),
                proFeature: ProFeatureKey.orders,
                onTap: () => context.push('/menus/$menuId/table-orders'),
              ),
              row(
                icon: Icons.shopping_bag_outlined,
                label: s.t('onlineOrdersTab'),
                onTap: () => context.push('/menus/$menuId/online-orders'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoreSectionGroup(
            title: s.t('moreSectionOperations'),
            children: [
              row(
                icon: Icons.table_bar_outlined,
                label: s.t('tablesTab'),
                proFeature: ProFeatureKey.tables,
                onTap: () => context.push('/menus/$menuId/tables'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoreSectionGroup(
            title: s.t('moreSectionAccount'),
            children: [
              MoreRow(
                icon: Icons.credit_card_outlined,
                label: isFree
                    ? s.t('proUpgradeTitle')
                    : s.t('subscriptionTitle'),
                onTap: openSubscription,
              ),
              MoreRow(
                icon: Icons.lock_outline_rounded,
                label: s.t('changePasswordTitle'),
                onTap: () => context.push('/menus/$menuId/change-password'),
              ),
              MoreRow(
                icon: Icons.receipt_long_outlined,
                label: s.t('paymentHistoryTitle'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PaymentHistoryScreen(
                      menuId: menuId,
                      fallbackRoute: '/menus/$menuId/more',
                    ),
                  ),
                ),
              ),
              MoreRow(
                icon: Icons.support_agent_outlined,
                label: s.t('contactUs'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ContactScreen(fallbackRoute: '/menus/$menuId/more'),
                  ),
                ),
              ),
              MoreRow(
                icon: Icons.privacy_tip_outlined,
                label: s.t('privacyPolicy'),
                onTap: () => launchContactUrl(
                  kPrivacyPolicyUrl,
                  context: context,
                ),
              ),
              MoreRow(
                icon: Icons.gavel_outlined,
                label: s.t('termsAndConditions'),
                onTap: () => launchContactUrl(
                  kTermsAndConditionsUrl,
                  context: context,
                ),
              ),
              MoreRow(
                icon: Icons.person_remove_outlined,
                label: s.t('deleteAccountTitle'),
                onTap: () => context.push('/menus/$menuId/delete-account'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoreLogoutRow(
            label: s.t('logout'),
            enabled: !isLoggingOut,
            onTap: () => performOwnerLogout(ref, context: context),
          ),
          const SizedBox(height: AppSpacing.md),
          MoreBrandFooter(
            label: s.t('ensBrandFooter'),
            brandLabel: 'ENS.EG',
            onBrandTap: () async {
              final uri = Uri.parse(kEnsBrandUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
