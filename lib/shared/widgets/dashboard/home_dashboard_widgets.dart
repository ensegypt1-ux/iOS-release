import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:qr_flutter/qr_flutter.dart';

import '../../../features/menus/data/menu_templates.dart';
import '../../../features/menus/widgets/design_template_preview.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../theme/app_theme.dart';
import '../catalog_responsive.dart';
import '../ensmenu_brand_ui.dart';

abstract final class DashboardSpacing {
  static const double section = 18;
  static const double inline = 10;
  static const double tight = 6;
  static const double card = 16;
}

String formatDashboardRelativeTime(String iso, String locale) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final diff = DateTime.now().difference(parsed.toLocal());
  if (diff.inMinutes < 1) return locale == 'ar' ? 'الآن' : 'Just now';
  if (diff.inHours < 1) {
    return locale == 'ar'
        ? 'منذ ${diff.inMinutes} د'
        : '${diff.inMinutes}m ago';
  }
  if (diff.inDays < 1) {
    return locale == 'ar' ? 'منذ ${diff.inHours} س' : '${diff.inHours}h ago';
  }
  if (diff.inDays < 7) {
    return locale == 'ar' ? 'منذ ${diff.inDays} ي' : '${diff.inDays}d ago';
  }
  return DateFormat.yMMMd(locale == 'ar' ? 'ar' : 'en').format(parsed.toLocal());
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
    this.menuTheme,
    this.onPreview,
    this.onTemplatePreviewTap,
    this.previewLabel,
  });

  final String restaurantName;
  final String statusLabel;
  final bool isActive;
  final String? subtitle;
  final String? logoUrl;
  final String? menuUrl;
  final String? menuTheme;
  final VoidCallback? onPreview;
  final VoidCallback? onTemplatePreviewTap;
  final String? previewLabel;

  @override
  Widget build(BuildContext context) {
    final displayUrl = menuUrl != null && menuUrl!.isNotEmpty
        ? menuUrl!.replaceFirst(RegExp(r'^https?://'), '')
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
              const SizedBox(width: DashboardSpacing.inline),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurantName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            letterSpacing: -0.2,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.3,
                            ),
                      ),
                    ],
                    const SizedBox(height: DashboardSpacing.tight),
                    MenuStatusBadge(label: statusLabel, isActive: isActive),
                  ],
                ),
              ),
              const SizedBox(width: DashboardSpacing.tight),
              _TemplatePreviewThumb(
                theme: menuTheme,
                onTap: onTemplatePreviewTap,
              ),
            ],
          ),
          if (displayUrl != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.pageBackground.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.75),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.language_rounded,
                    size: 14,
                    color: AppColors.textSubtle,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      displayUrl,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onPreview != null) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: onPreview,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        foregroundColor: AppColors.accentPurple,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: Text(
                        previewLabel ?? 'Preview',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TemplatePreviewThumb extends StatelessWidget {
  const _TemplatePreviewThumb({this.theme, this.onTap});

  final String? theme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final template = templateForTheme(theme);
    final child = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 56,
        height: 42,
        child: DesignTemplatePreview(
          template: template,
          height: 42,
          animate: false,
        ),
      ),
    );

    if (onTap == null) return child;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.accentPurple.withValues(alpha: 0.2),
            ),
          ),
          child: child,
        ),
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
          ? Image.network(
              logoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.storefront_rounded,
                color: AppColors.accentPurple,
              ),
            )
          : const Icon(
              Icons.storefront_rounded,
              color: AppColors.accentPurple,
            ),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(tight ? 8 : 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: stat.iconBackgroundColor ?? AppColors.softPurple,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              stat.icon,
              size: 15,
              color: stat.iconColor ?? AppColors.accentPurple,
            ),
          ),
          SizedBox(height: tight ? 6 : 0),
          if (!tight) const Spacer(),
          Text(
            stat.value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: tight ? 18 : 20,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
          ),
          Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  height: 1.2,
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
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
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
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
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
  final type = entry.entityType.toLowerCase();
  if (type == 'order' || entry.isTableOrder) {
    return Icons.receipt_long_rounded;
  }
  if (type.contains('item') || type.contains('product')) {
    return Icons.restaurant_rounded;
  }
  if (type.contains('category')) return Icons.folder_open_rounded;
  if (type.contains('staff')) return Icons.people_outline_rounded;
  if (type.contains('table')) return Icons.table_bar_rounded;
  if (type.contains('ad')) return Icons.campaign_outlined;
  return Icons.history_rounded;
}

Color _activityIconColorForEntry(MenuActivityEntry entry) {
  if (entry.isTableOrder) return const Color(0xFF059669);
  final type = entry.entityType.toLowerCase();
  if (type.contains('item') || type.contains('product')) {
    return AppColors.accentPurple;
  }
  return AppColors.textSecondary;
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
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: DashboardSpacing.tight,
      crossAxisSpacing: DashboardSpacing.tight,
      childAspectRatio: 1.05,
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
                border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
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

class DashboardCompactQrCard extends StatefulWidget {
  const DashboardCompactQrCard({
    super.key,
    required this.qrUrl,
    required this.menuLinkUrl,
    required this.scanCount,
    required this.title,
    required this.scanCountLabel,
    required this.copyLabel,
    required this.previewLabel,
    required this.poweredByLabel,
    this.centerLogoUrl,
    this.onCopy,
    this.onPreview,
  });

  final String qrUrl;
  final String menuLinkUrl;
  final int scanCount;
  final String title;
  final String scanCountLabel;
  final String copyLabel;
  final String previewLabel;
  final String poweredByLabel;
  final String? centerLogoUrl;
  final VoidCallback? onCopy;
  final VoidCallback? onPreview;

  @override
  State<DashboardCompactQrCard> createState() => _DashboardCompactQrCardState();
}

class _DashboardCompactQrCardState extends State<DashboardCompactQrCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final hasQr = widget.qrUrl.isNotEmpty;
    final displayUrl = widget.menuLinkUrl.isNotEmpty
        ? widget.menuLinkUrl.replaceFirst(RegExp(r'^https?://'), '')
        : '—';

    return EnsmenuDashboardCard(
      padding: const EdgeInsets.all(14),
      onTap: hasQr ? () => setState(() => _expanded = !_expanded) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _qrThumb(size: _expanded ? 96 : 48),
              const SizedBox(width: DashboardSpacing.inline),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.scanCountLabel}: ${widget.scanCount}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentPurple,
                          ),
                    ),
                    Text(
                      displayUrl,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: AppColors.textSubtle,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                color: AppColors.textSubtle,
                size: 20,
              ),
            ],
          ),
          if (_expanded && hasQr) ...[
            const SizedBox(height: 10),
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: QrImageView(
                  data: widget.qrUrl,
                  size: 168,
                  embeddedImage: widget.centerLogoUrl != null &&
                          widget.centerLogoUrl!.isNotEmpty
                      ? NetworkImage(widget.centerLogoUrl!)
                      : null,
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size(36, 36),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.poweredByLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.textSubtle,
                  ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: widget.onCopy,
                  icon: const Icon(Icons.link_rounded, size: 14),
                  label: Text(widget.copyLabel),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentPurple,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onPreview,
                  icon: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: Text(widget.previewLabel),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qrThumb({required double size}) {
    if (widget.qrUrl.isEmpty) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.pageBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(Icons.qr_code_2_rounded, size: size * 0.45),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: QrImageView(data: widget.qrUrl, size: size - 8),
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
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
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
          Text(
            formatDashboardRelativeTime(entry.createdAt, locale),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSubtle,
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
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 1.05,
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
          childAspectRatio: 1.65,
          children: List.generate(
            4,
            (_) => Container(
              margin: const EdgeInsets.all(3),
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
