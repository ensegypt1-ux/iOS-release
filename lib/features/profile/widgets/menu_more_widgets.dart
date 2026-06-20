import 'package:flutter/material.dart';

import '../../../core/utils/resolve_asset_url.dart';
import '../../../shared/widgets/ens_network_image.dart';
import '../../../theme/app_theme.dart';

class MoreAccountCard extends StatelessWidget {
  const MoreAccountCard({
    super.key,
    required this.name,
    required this.email,
    this.avatarUrl,
    required this.planLabel,
    required this.isPro,
  });

  final String name;
  final String email;
  final String? avatarUrl;
  final String planLabel;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final initial =
        (name.isNotEmpty ? name[0] : email[0]).toUpperCase();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              width: 40,
              height: 40,
              child: avatarUrl != null && avatarUrl!.trim().isNotEmpty
                  ? EnsNetworkImage(
                      imageUrl: resolveAssetUrl(avatarUrl),
                      fit: BoxFit.cover,
                      placeholder: _AvatarFallback(initial: initial),
                    )
                  : _AvatarFallback(initial: initial),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isNotEmpty ? name : email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isPro
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                  : AppColors.pageBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isPro
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.25)
                    : AppColors.border,
              ),
            ),
            child: Text(
              planLabel,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isPro
                    ? Theme.of(context).colorScheme.primary
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class MoreProBanner extends StatelessWidget {
  const MoreProBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String ctaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppColors.pageBackground,
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                  child: Text(ctaLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MoreSectionGroup extends StatelessWidget {
  const MoreSectionGroup({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.75),
              letterSpacing: 0.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border.withValues(alpha: 0.7),
                    indent: 40,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class MoreRow extends StatelessWidget {
  const MoreRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.locked = false,
    this.showProBadge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool locked;
  final bool showProBadge;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final iconColor = locked
        ? AppColors.textSubtle
        : AppColors.textSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: locked ? AppColors.textSubtle : AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
              if (showProBadge) ...[
                const _ProBadge(),
                const SizedBox(width: 6),
              ],
              Icon(
                isRtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 18,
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

class MoreLogoutRow extends StatelessWidget {
  const MoreLogoutRow({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
            color: AppColors.error.withValues(alpha: 0.04),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: enabled
                      ? AppColors.error
                      : AppColors.error.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? AppColors.error
                        : AppColors.error.withValues(alpha: 0.45),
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

class MoreBrandFooter extends StatelessWidget {
  const MoreBrandFooter({
    super.key,
    required this.label,
    required this.brandLabel,
    this.onBrandTap,
  });

  final String label;
  final String brandLabel;
  final VoidCallback? onBrandTap;

  @override
  Widget build(BuildContext context) {
    final parts = label.split('ENS.EG');
    final prefix = parts.isNotEmpty ? parts.first.trim() : label;
    final suffix = parts.length > 1 ? parts.sublist(1).join('ENS.EG').trim() : '';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (prefix.isNotEmpty)
              Text(
                '$prefix ',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSubtle.withValues(alpha: 0.9),
                ),
              ),
            GestureDetector(
              onTap: onBrandTap,
              child: Text(
                brandLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.85),
                ),
              ),
            ),
            if (suffix.isNotEmpty)
              Text(
                ' $suffix',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSubtle.withValues(alpha: 0.9),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: Color(0xFFB45309),
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
