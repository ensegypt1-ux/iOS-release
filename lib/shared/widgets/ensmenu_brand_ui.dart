import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum EnsmenuBackgroundVariant { auth, splash }

class EnsmenuBrandBackground extends StatelessWidget {
  const EnsmenuBrandBackground({
    super.key,
    required this.child,
    this.variant = EnsmenuBackgroundVariant.auth,
  });

  final Widget child;
  final EnsmenuBackgroundVariant variant;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: variant == EnsmenuBackgroundVariant.splash
            ? AppGradients.splashBackground
            : AppGradients.authBackground,
      ),
      child: child,
    );
  }
}

class EnsmenuAuthCard extends StatelessWidget {
  const EnsmenuAuthCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.authCard,
      ),
      child: child,
    );
  }
}

class EnsmenuDashboardCard extends StatelessWidget {
  const EnsmenuDashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.9),
        ),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: card,
      ),
    );
  }
}

class EnsmenuStatCard extends StatelessWidget {
  const EnsmenuStatCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.iconBackgroundColor,
    this.iconColor,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color? iconBackgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final bg = iconBackgroundColor ?? AppColors.softPurple;
    final fg = iconColor ?? AppColors.accentPurple;

    return EnsmenuDashboardCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: fg, size: 24),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1,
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
