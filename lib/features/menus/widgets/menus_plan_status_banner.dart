import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../shared/models/auth_user.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/menus_home_theme.dart';

/// Home hero: page identity on top, plan and menu quota underneath.
///
/// These used to be two stacked blocks (a plain page title plus a white plan
/// card) that repeated the app bar title. Merging them removes that repetition
/// and gives the screen a single opening statement.
class MenusPlanStatusBanner extends StatelessWidget {
  const MenusPlanStatusBanner({
    super.key,
    required this.subscription,
    required this.menuCount,
    required this.maxMenus,
    required this.s,
    this.onUpgrade,
  });

  final SubscriptionInfo? subscription;
  final int menuCount;
  final int maxMenus;
  final AppStrings s;
  final VoidCallback? onUpgrade;

  @override
  Widget build(BuildContext context) {
    final tier = resolveOwnerPlanTier(subscription);
    final planName = ownerPlanDisplayName(subscription, s);
    final usageLabel = s
        .t('menusUsageLabel')
        .replaceAll('{count}', '$menuCount')
        .replaceAll('{max}', '$maxMenus');
    final progress = maxMenus <= 0
        ? 0.0
        : (menuCount / maxMenus).clamp(0.0, 1.0);
    final isNearLimit = menuCount >= maxMenus;

    final planIcon = switch (tier) {
      OwnerPlanTier.pro => Icons.verified_rounded,
      OwnerPlanTier.custom => Icons.workspace_premium_outlined,
      OwnerPlanTier.free => Icons.account_circle_outlined,
    };

    final showUpgrade = tier == OwnerPlanTier.free && onUpgrade != null;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MenusHomeRadii.hero),
        gradient: MenusHomeGradients.hero,
        boxShadow: MenusHomeShadows.hero,
      ),
      child: Stack(
        children: [
          const PositionedDirectional(
            top: -46,
            end: -34,
            child: _HeroGlow(size: 148, color: AppColors.glowPurple),
          ),
          const PositionedDirectional(
            bottom: -60,
            start: -30,
            child: _HeroGlow(size: 136, color: AppColors.primaryIndigo),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _HeroGlassIcon(icon: Icons.storefront_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('menus'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            s.t('menusSubtitle'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      planIcon,
                      size: 15,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        s.t('currentPlanLabel'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      usageLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isNearLimit
                            ? const Color(0xFFFCD34D)
                            : Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        planName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    // Sits beside the plan name rather than the page title, so
                    // the title keeps the full width for its two lines.
                    if (showUpgrade) ...[
                      const SizedBox(width: 10),
                      _HeroUpgradeButton(
                        label: s.t('upgradePlan'),
                        onTap: onUpgrade!,
                      ),
                    ] else if (tier == OwnerPlanTier.pro) ...[
                      const SizedBox(width: 10),
                      _HeroBadge(label: s.t('planProBadge')),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isNearLimit ? const Color(0xFFFCD34D) : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Out-of-focus colour blob behind the hero content; the container clips it.
class _HeroGlow extends StatelessWidget {
  const _HeroGlow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _HeroGlassIcon extends StatelessWidget {
  const _HeroGlassIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(MenusHomeRadii.thumb),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, size: 22, color: Colors.white),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome_rounded, size: 11, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroUpgradeButton extends StatelessWidget {
  const _HeroUpgradeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
        splashColor: AppColors.softPurple,
        highlightColor: AppColors.softPurple.withValues(alpha: 0.6),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 10, 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              menusForwardArrowIcon(
                context,
                size: 13,
                color: AppColors.primaryDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void openMenusListUpgrade(BuildContext context, int? firstMenuId) {
  if (firstMenuId == null) return;
  context.push('/menus/$firstMenuId/subscription');
}

/// Pro at menu quota — open subscription screen where extra-menu purchase lives.
void openMenusListExtraMenus(BuildContext context, int? firstMenuId) {
  openMenusListUpgrade(context, firstMenuId);
}
