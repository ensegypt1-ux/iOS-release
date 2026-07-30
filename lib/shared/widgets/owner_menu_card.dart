import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/utils/public_menu_url.dart';
import '../../shared/models/menu.dart';
import '../../theme/app_theme.dart';
import '../../theme/menus_home_theme.dart';
import 'ens_network_image.dart';

class OwnerMenuCard extends StatelessWidget {
  const OwnerMenuCard({
    super.key,
    required this.menu,
    required this.locale,
    required this.activeLabel,
    required this.pausedLabel,
    required this.manageLabel,
    required this.previewLabel,
    required this.createdAtLabel,
    required this.updatedAtLabel,
    required this.isToggling,
    required this.isBusy,
    required this.onManage,
    required this.onPreview,
    required this.onToggle,
    required this.onDelete,
    this.onCopy,
    this.description,
    this.inboxBadgeLabel,
    this.addToGroupLabel,
    this.onAddToGroup,
    this.removeFromGroupLabel,
    this.onRemoveFromGroup,
  });

  final MenuModel menu;
  final String locale;
  final String activeLabel;
  final String pausedLabel;
  final String manageLabel;
  final String previewLabel;
  final String createdAtLabel;
  final String updatedAtLabel;
  final bool isToggling;
  final bool isBusy;
  final VoidCallback onManage;
  final VoidCallback onPreview;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onCopy;
  final String? description;
  final String? inboxBadgeLabel;
  final String? addToGroupLabel;
  final VoidCallback? onAddToGroup;
  final String? removeFromGroupLabel;
  final VoidCallback? onRemoveFromGroup;

  String? _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    return DateFormat.yMMMd(
      locale == 'ar' ? 'ar' : 'en',
    ).format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = locale == 'ar';
    final logoUrl = menu.logo ?? '';
    final urls = PublicMenuUrls.forMenu(slug: menu.slug, menuId: menu.id);
    final displayUrl = urls.linkDisplayUrl.isNotEmpty
        ? urls.linkDisplayUrl
        : (menu.slug.isNotEmpty ? menu.slug : '');
    final created = _formatDate(menu.createdAt);
    final updated = _formatDate(menu.updatedAt);
    final localizedDescription = isRtl
        ? (menu.descriptionAr ?? menu.descriptionEn)
        : (menu.descriptionEn ?? menu.descriptionAr);
    final cardDescription = description ?? localizedDescription;
    final hasMeta = displayUrl.isNotEmpty || created != null || updated != null;
    final hasGroupActions =
        (onAddToGroup != null && addToGroupLabel != null) ||
        (onRemoveFromGroup != null && removeFromGroupLabel != null);

    // A paused menu keeps the white surface and says so through its border and
    // pill; the old amber wash made every paused card shout across the list.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: menusHomeCard(
        borderColor: menu.isActive
            ? null
            : AppColors.warning.withValues(alpha: 0.34),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MenuLogoThumb(logoUrl: logoUrl, isActive: menu.isActive),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.localizedName(locale),
                        maxLines: 2,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _StatusPill(
                            isActive: menu.isActive,
                            activeLabel: activeLabel,
                            inactiveLabel: pausedLabel,
                          ),
                          if (inboxBadgeLabel != null &&
                              inboxBadgeLabel!.isNotEmpty)
                            _InboxBadge(label: inboxBadgeLabel!),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _CardIconActions(
                  children: [
                    _IconActionButton(
                      icon: menu.isActive
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: menu.isActive
                          ? const Color(0xFFB45309)
                          : const Color(0xFF047857),
                      backgroundColor: menu.isActive
                          ? AppColors.warning.withValues(alpha: 0.1)
                          : AppColors.success.withValues(alpha: 0.1),
                      borderColor: menu.isActive
                          ? AppColors.warning.withValues(alpha: 0.28)
                          : AppColors.success.withValues(alpha: 0.28),
                      loading: isToggling,
                      onTap: isBusy || isToggling ? null : onToggle,
                    ),
                    if (onCopy != null)
                      _IconActionButton(
                        icon: Icons.copy_all_outlined,
                        color: AppColors.textSecondary,
                        backgroundColor: Colors.transparent,
                        borderColor: AppColors.border,
                        onTap: isBusy ? null : onCopy,
                      ),
                    _IconActionButton(
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.textSecondary,
                      backgroundColor: Colors.transparent,
                      borderColor: AppColors.border,
                      onTap: isBusy ? null : onDelete,
                    ),
                  ],
                ),
              ],
            ),
            if (cardDescription != null && cardDescription.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                cardDescription,
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
            if (hasMeta) ...[
              const SizedBox(height: 12),
              _MetaStrip(
                displayUrl: displayUrl,
                created: created,
                updated: updated,
                createdAtLabel: createdAtLabel,
                updatedAtLabel: updatedAtLabel,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _CardButton(
                    label: manageLabel,
                    icon: Icons.tune_rounded,
                    filled: true,
                    onTap: isBusy ? null : onManage,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _CardButton(
                    label: previewLabel,
                    icon: Icons.visibility_outlined,
                    filled: false,
                    onTap: isBusy ? null : onPreview,
                  ),
                ),
              ],
            ),
            if (hasGroupActions) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onAddToGroup != null && addToGroupLabel != null)
                    _GroupChipButton(
                      icon: Icons.group_add_outlined,
                      label: addToGroupLabel!,
                      accent: AppColors.accentPurple,
                      onTap: isBusy ? null : onAddToGroup,
                    ),
                  if (onRemoveFromGroup != null && removeFromGroupLabel != null)
                    _GroupChipButton(
                      icon: Icons.group_remove_outlined,
                      label: removeFromGroupLabel!,
                      accent: AppColors.textSecondary,
                      onTap: isBusy ? null : onRemoveFromGroup,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Keeps the secondary controls as one visual cluster instead of three loose
/// buttons competing with the menu name.
class _CardIconActions extends StatelessWidget {
  const _CardIconActions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          children[i],
        ],
      ],
    );
  }
}

/// Quiet inset strip for the public link and the two timestamps.
class _MetaStrip extends StatelessWidget {
  const _MetaStrip({
    required this.displayUrl,
    required this.created,
    required this.updated,
    required this.createdAtLabel,
    required this.updatedAtLabel,
  });

  final String displayUrl;
  final String? created;
  final String? updated;
  final String createdAtLabel;
  final String updatedAtLabel;

  @override
  Widget build(BuildContext context) {
    final hasDates = created != null || updated != null;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(MenusHomeRadii.inset),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (displayUrl.isNotEmpty)
            Row(
              children: [
                Icon(
                  Icons.link_rounded,
                  size: 14,
                  color: AppColors.textSubtle.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    displayUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ],
            ),
          if (displayUrl.isNotEmpty && hasDates) const SizedBox(height: 7),
          if (hasDates)
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (created != null)
                  _MetaEntry(label: createdAtLabel, value: created!),
                if (updated != null)
                  _MetaEntry(label: updatedAtLabel, value: updated!),
              ],
            ),
        ],
      ),
    );
  }
}

class _MetaEntry extends StatelessWidget {
  const _MetaEntry({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSubtle,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _InboxBadge extends StatelessWidget {
  const _InboxBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inbox_rounded,
            size: 11,
            color: AppColors.accentPurple,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.accentPurple,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuLogoThumb extends StatelessWidget {
  const _MenuLogoThumb({required this.logoUrl, required this.isActive});

  final String logoUrl;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    const size = 54.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.softPurple, Color(0xFFEDE9FE)],
        ),
        borderRadius: BorderRadius.circular(MenusHomeRadii.thumb),
        border: Border.all(
          color: isActive
              ? AppColors.border.withValues(alpha: 0.9)
              : AppColors.warning.withValues(alpha: 0.3),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl.isNotEmpty
          ? EnsNetworkImage(
              imageUrl: logoUrl,
              fit: BoxFit.cover,
              width: size,
              height: size,
              placeholder: const _MenuLogoFallback(),
            )
          : const _MenuLogoFallback(),
    );
  }
}

class _MenuLogoFallback extends StatelessWidget {
  const _MenuLogoFallback();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.restaurant_rounded,
        color: AppColors.accentPurple.withValues(alpha: 0.8),
        size: 22,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.isActive,
    required this.activeLabel,
    required this.inactiveLabel,
  });

  final bool isActive;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    final accent = isActive ? const Color(0xFF047857) : const Color(0xFFB45309);
    final dot = isActive ? AppColors.success : AppColors.warning;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: dot.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MenusHomeRadii.pill),
        border: Border.all(color: dot.withValues(alpha: 0.26)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isActive ? activeLabel : inactiveLabel,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconActionButton extends StatelessWidget {
  const _IconActionButton({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.control);
    final enabled = onTap != null;

    return Material(
      color: backgroundColor,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: color.withValues(alpha: 0.12),
        highlightColor: color.withValues(alpha: 0.08),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor),
          ),
          child: SizedBox(
            width: 34,
            height: 34,
            child: loading
                ? Padding(
                    padding: const EdgeInsets.all(9),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                : Icon(
                    icon,
                    size: 17,
                    color: enabled ? color : color.withValues(alpha: 0.4),
                  ),
          ),
        ),
      ),
    );
  }
}

/// One button shape for the card footer so the primary and secondary actions
/// share height, radius and label metrics exactly.
class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.control);
    final enabled = onTap != null;
    final foreground = filled
        ? Colors.white
        : (enabled ? AppColors.textPrimary : AppColors.textSubtle);

    return Material(
      color: filled ? Colors.transparent : AppColors.background,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: filled
            ? Colors.white.withValues(alpha: 0.16)
            : AppColors.softPurple,
        highlightColor: filled
            ? Colors.white.withValues(alpha: 0.1)
            : AppColors.softPurple.withValues(alpha: 0.6),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: filled && enabled ? MenusHomeGradients.action : null,
            color: filled && !enabled ? AppColors.border : null,
            border: filled
                ? null
                : Border.all(
                    color: enabled
                        ? AppColors.borderStrong.withValues(alpha: 0.9)
                        : AppColors.border,
                  ),
            boxShadow: filled && enabled
                ? MenusHomeShadows.primaryButton
                : null,
          ),
          child: SizedBox(
            height: 42,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: filled
                      ? Colors.white
                      : (enabled
                            ? AppColors.textSecondary
                            : AppColors.textSubtle),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 12.5,
                      fontWeight: filled ? FontWeight.w800 : FontWeight.w600,
                    ),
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

class _GroupChipButton extends StatelessWidget {
  const _GroupChipButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(MenusHomeRadii.pill);

    return Material(
      color: accent.withValues(alpha: 0.07),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: accent.withValues(alpha: 0.14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: accent),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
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
