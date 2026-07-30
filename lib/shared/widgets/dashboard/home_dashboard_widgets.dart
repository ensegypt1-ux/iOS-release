import 'package:flutter/material.dart';

import '../../../core/utils/public_menu_url.dart';
import '../../../core/utils/styled_qr.dart';
import '../../../features/menus/data/activity_log_display.dart';

import '../../../shared/models/menu_activity.dart';
import '../../../shared/widgets/ens_network_image.dart';
import '../../../theme/app_theme.dart';
import '../catalog_responsive.dart';
import '../ensmenu_brand_ui.dart';

abstract final class DashboardSpacing {
  static const double section = 18;
  static const double inline = 10;
  static const double tight = 6;
  static const double card = 16;
}

/// Hub / dashboard activity timestamps — same relative format as the web &
/// full Activity Log (handles JS `GMT+0000 (...)` audit dates).
String formatDashboardRelativeTime(String iso, String locale) {
  return formatAuditActivityTime(iso, locale);
}

class DashboardHeroHeader extends StatelessWidget {
  const DashboardHeroHeader({
    super.key,
    required this.restaurantName,
    required this.statusLabel,
    required this.isActive,
    this.subtitle,
    this.logoUrl,
    this.menuUrl,
    this.menuUrlHint,
    this.onPreview,
    this.previewLabel,
    this.onCopy,
    this.copyLabel,
  });

  final String restaurantName;
  final String statusLabel;
  final bool isActive;
  final String? subtitle;
  final String? logoUrl;
  final String? menuUrl;

  /// Subtle tip shown under the public menu URL (does not affect tap/preview).
  final String? menuUrlHint;
  final VoidCallback? onPreview;
  final String? previewLabel;
  final VoidCallback? onCopy;
  final String? copyLabel;

  @override
  Widget build(BuildContext context) {
    final displayUrl = menuUrl != null && menuUrl!.isNotEmpty
        ? ensureLaunchableMenuUrl(menuUrl!)
        : null;
    final hasDisplayUrl = displayUrl != null && displayUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LogoThumb(logoUrl: logoUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            restaurantName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                  letterSpacing: -0.25,
                                ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        MenuStatusBadge(label: statusLabel, isActive: isActive),
                      ],
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (hasDisplayUrl) ...[
            const SizedBox(height: 14),
            _PublicMenuUrlCard(
              displayUrl: displayUrl,
              onPreview: onPreview,
              previewLabel: previewLabel ?? 'Preview',
              onCopy: onCopy,
              copyLabel: copyLabel ?? 'Copy',
            ),
            if (menuUrlHint != null && menuUrlHint!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              DashboardInfoHint(text: menuUrlHint!),
            ],
          ],
        ],
      ),
    );
  }
}

/// Compact public-menu URL row with balanced Preview + Copy actions.
class _PublicMenuUrlCard extends StatelessWidget {
  const _PublicMenuUrlCard({
    required this.displayUrl,
    required this.previewLabel,
    required this.copyLabel,
    this.onPreview,
    this.onCopy,
  });

  final String displayUrl;
  final String previewLabel;
  final String copyLabel;
  final VoidCallback? onPreview;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.softPurple.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            displayUrl,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
              letterSpacing: -0.2,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _UrlActionButton(
                  icon: Icons.open_in_new_rounded,
                  label: previewLabel,
                  onPressed: onPreview,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _UrlActionButton(
                  icon: Icons.copy_rounded,
                  label: copyLabel,
                  onPressed: onCopy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UrlActionButton extends StatelessWidget {
  const _UrlActionButton({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Material(
      color: AppColors.background.withValues(alpha: enabled ? 0.92 : 0.55),
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: AppColors.accentPurple.withValues(
                alpha: enabled ? 0.16 : 0.08,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.max,
            children: [
              Icon(
                icon,
                size: 14,
                color: enabled ? AppColors.accentPurple : AppColors.textSubtle,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: enabled
                        ? AppColors.accentPurple
                        : AppColors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Soft info/hint row used under dashboard surfaces (URL tips, etc.).
class DashboardInfoHint extends StatelessWidget {
  const DashboardInfoHint({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.softPurple.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 15,
            color: AppColors.accentPurple.withValues(alpha: 0.75),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                height: 1.4,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoThumb extends StatelessWidget {
  const _LogoThumb({this.logoUrl});

  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.15),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl != null && logoUrl!.isNotEmpty
          ? EnsNetworkImage(
              imageUrl: logoUrl,
              fit: BoxFit.cover,
              width: 52,
              height: 52,
              placeholder: const Icon(
                Icons.storefront_rounded,
                color: AppColors.accentPurple,
              ),
            )
          : const Icon(Icons.storefront_rounded, color: AppColors.accentPurple),
    );
  }
}

class MenuStatusBadge extends StatelessWidget {
  const MenuStatusBadge({
    super.key,
    required this.label,
    required this.isActive,
  });

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF059669) : Colors.amber.shade900;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFFD1FAE5).withValues(alpha: 0.55)
            : Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DashboardSpacing.tight),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.15,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentPurple,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DashboardCompactStat {
  const DashboardCompactStat({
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
}

class DashboardCompactStatGrid extends StatelessWidget {
  const DashboardCompactStatGrid({super.key, required this.stats});

  final List<DashboardCompactStat> stats;

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = dashboardStatCrossAxisCount(context);
    final useLandscapeTightLayout =
        crossAxisCount >= 4 && isLandscapeLayout(context);

    if (useLandscapeTightLayout) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final gap = DashboardSpacing.tight;
          final cellWidth =
              (constraints.maxWidth - gap * (crossAxisCount - 1)) /
              crossAxisCount;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: stats
                .map(
                  (stat) => SizedBox(
                    width: cellWidth,
                    child: _CompactStatCell(stat: stat, tight: true),
                  ),
                )
                .toList(),
          );
        },
      );
    }

    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: DashboardSpacing.tight,
      crossAxisSpacing: DashboardSpacing.tight,
      childAspectRatio: dashboardStatChildAspectRatio(context, crossAxisCount),
      children: stats
          .map((stat) => _CompactStatCell(stat: stat, tight: false))
          .toList(),
    );
  }
}

class _CompactStatCell extends StatelessWidget {
  const _CompactStatCell({required this.stat, required this.tight});

  final DashboardCompactStat stat;
  final bool tight;

  static const double _iconBox = 20;
  static const double _iconGlyph = 11;
  static const double _padH = 8;
  static const double _padV = 6;
  static const double _gapIconToValue = 4;
  static const double _gapValueToLabel = 1;

  @override
  Widget build(BuildContext context) {
    final valueSize = tight ? 15.0 : 16.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: _padH, vertical: _padV),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: _iconBox,
            height: _iconBox,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: stat.iconBackgroundColor ?? AppColors.softPurple,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              stat.icon,
              size: _iconGlyph,
              color: stat.iconColor ?? AppColors.accentPurple,
            ),
          ),
          const SizedBox(height: _gapIconToValue),
          Text(
            stat.value,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: valueSize,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: _gapValueToLabel),
          Text(
            stat.label,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardQuickLinkTile extends StatelessWidget {
  const DashboardQuickLinkTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.iconBackgroundColor,
    this.iconColor,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconBackgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final bg = iconBackgroundColor ?? AppColors.softPurple;
    final fg = iconColor ?? AppColors.accentPurple;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(DashboardSpacing.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DashboardSpacing.card),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashboardSpacing.card),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: fg, size: 20),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textSubtle.withValues(alpha: 0.8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardQuickLinksGrid extends StatelessWidget {
  const DashboardQuickLinksGrid({
    super.key,
    required this.children,
    this.spacing = DashboardSpacing.tight,
  });

  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final columns = dashboardQuickLinkCrossAxisCount(context);
    if (columns <= 1) {
      return Column(
        children: List.generate(children.length, (index) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index < children.length - 1 ? spacing : 0,
            ),
            child: children[index],
          );
        }),
      );
    }

    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      childAspectRatio: 2.8,
      children: children,
    );
  }
}

/// Subtle Pro mention — kept away from core dashboard sections like activity.
class DashboardProTeaser extends StatelessWidget {
  const DashboardProTeaser({
    super.key,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.workspace_premium_outlined,
              size: 18,
              color: AppColors.accentPurple,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              actionLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardActivityPanel extends StatelessWidget {
  const DashboardActivityPanel({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.entries,
    required this.loading,
    required this.emptyLabel,
    required this.emptyHint,
    required this.locale,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final List<MenuActivityEntry> entries;
  final bool loading;
  final String emptyLabel;
  final String emptyHint;
  final String locale;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(DashboardSpacing.card),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onAction,
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          MobileActivityList(
            entries: entries,
            loading: loading,
            emptyLabel: emptyLabel,
            emptyHint: emptyHint,
            locale: locale,
            embedded: true,
          ),
        ],
      ),
    );
  }
}

IconData _activityIconForEntry(MenuActivityEntry entry) {
  if (entry.isTableOrder) return Icons.receipt_long_rounded;
  return auditCategoryIcon(resolveAuditCategory(entry));
}

Color _activityIconColorForEntry(MenuActivityEntry entry) {
  if (entry.isTableOrder) return const Color(0xFF059669);
  return AppColors.accentPurple;
}

class DashboardActionItem {
  const DashboardActionItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.iconBackgroundColor,
    this.iconColor,
    this.proLocked = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconBackgroundColor;
  final Color? iconColor;
  final bool proLocked;
}

class DashboardActionGrid extends StatelessWidget {
  const DashboardActionGrid({super.key, required this.actions});

  final List<DashboardActionItem> actions;

  @override
  Widget build(BuildContext context) {
    final columns = isCompactPhone(context) ? 2 : 3;
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: DashboardSpacing.tight,
      crossAxisSpacing: DashboardSpacing.tight,
      childAspectRatio: isCompactPhone(context) ? 1.15 : 1.05,
      children: actions.map((action) {
        final bg = action.iconBackgroundColor ?? AppColors.softPurple;
        final fg = action.iconColor ?? AppColors.accentPurple;
        return Material(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: action.onTap,
            borderRadius: BorderRadius.circular(14),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.85),
                ),
                boxShadow: AppShadows.card,
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(action.icon, color: fg, size: 17),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          action.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (action.proLocked)
                    PositionedDirectional(
                      top: 6,
                      end: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentPurple.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'PRO',
                          style: TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentPurple,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class DashboardCompactQrCard extends StatelessWidget {
  const DashboardCompactQrCard({
    super.key,
    required this.qrUrl,
    required this.menuLinkUrl,
    required this.scanCount,
    required this.scanCountLabel,
    required this.hintText,
    this.centerLogoUrl,
    this.onOpenQrPage,
  });

  final String qrUrl;
  final String menuLinkUrl;
  final int scanCount;
  final String scanCountLabel;
  final String hintText;
  final String? centerLogoUrl;
  final VoidCallback? onOpenQrPage;

  static const double _qrPreviewSize = 88;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasQr = qrUrl.isNotEmpty;
    final displayUrl = menuLinkUrl.isNotEmpty
        ? menuLinkUrl.replaceFirst(RegExp(r'^https?://'), '')
        : '—';

    return EnsmenuDashboardCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      onTap: hasQr ? onOpenQrPage : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: hasQr
                  ? AppColors.textSubtle.withValues(alpha: 0.85)
                  : AppColors.border,
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -4),
            child: Column(
              children: [
                Center(child: _qrPreview()),
                const SizedBox(height: 6),
                Text(
                  displayUrl,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    height: 1.15,
                    letterSpacing: 0.1,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentPurple.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '$scanCountLabel: $scanCount',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accentPurple,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hintText,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.textSubtle,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _qrPreview() {
    if (qrUrl.isEmpty) {
      return Container(
        width: _qrPreviewSize,
        height: _qrPreviewSize,
        decoration: BoxDecoration(
          color: AppColors.pageBackground,
          borderRadius: BorderRadius.circular(AppRadii.card),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.9),
            strokeAlign: BorderSide.strokeAlignInside,
          ),
        ),
        child: Icon(
          Icons.qr_code_2_rounded,
          size: _qrPreviewSize * 0.4,
          color: AppColors.textSubtle,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: StyledQrView(
        data: qrUrl,
        size: _qrPreviewSize - 10,
        centerLogoUrl: centerLogoUrl,
      ),
    );
  }
}

class MobileActivityList extends StatelessWidget {
  const MobileActivityList({
    super.key,
    required this.entries,
    required this.loading,
    required this.emptyLabel,
    required this.locale,
    this.emptyHint,
    this.embedded = false,
  });

  final List<MenuActivityEntry> entries;
  final bool loading;
  final String emptyLabel;
  final String? emptyHint;
  final String locale;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Padding(
        padding: EdgeInsets.all(embedded ? 14 : AppSpacing.lg),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (entries.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          embedded ? 14 : AppSpacing.md,
          embedded ? 8 : AppSpacing.md,
          embedded ? 14 : AppSpacing.md,
          embedded ? 16 : AppSpacing.md,
        ),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.pageBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.schedule_rounded,
                size: 26,
                color: AppColors.textSubtle.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              emptyLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (emptyHint != null && emptyHint!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                emptyHint!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final list = Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              indent: embedded ? 52 : 48,
              endIndent: embedded ? 14 : 12,
              color: AppColors.border.withValues(alpha: 0.7),
            ),
          _ActivityRow(
            entry: entries[i],
            locale: locale,
            padding: EdgeInsets.symmetric(
              horizontal: embedded ? 14 : 12,
              vertical: embedded ? 11 : 10,
            ),
          ),
        ],
      ],
    );

    if (embedded) return list;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(DashboardSpacing.card),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: list,
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.entry,
    required this.locale,
    required this.padding,
  });

  final MenuActivityEntry entry;
  final String locale;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final icon = _activityIconForEntry(entry);
    final iconColor = _activityIconColorForEntry(entry);
    final subtitle = entry.userName?.trim();

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: AppColors.textSubtle,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              formatDashboardRelativeTime(entry.createdAt, locale),
              textAlign: TextAlign.end,
              softWrap: true,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSubtle,
                    height: 1.25,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardHomeSkeleton extends StatelessWidget {
  const DashboardHomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.border.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
        ),
        const SizedBox(height: DashboardSpacing.section),
        GridView.count(
          crossAxisCount: dashboardStatCrossAxisCount(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: dashboardStatChildAspectRatio(
            context,
            dashboardStatCrossAxisCount(context),
          ),
          children: List.generate(
            6,
            (_) => Container(
              decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        const SizedBox(height: DashboardSpacing.section),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DashboardSpacing.tight,
          crossAxisSpacing: DashboardSpacing.tight,
          childAspectRatio: 2.05,
          children: List.generate(
            4,
            (_) => Container(
              decoration: BoxDecoration(
                color: AppColors.border.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
