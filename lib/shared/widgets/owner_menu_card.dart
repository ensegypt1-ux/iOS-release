import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/utils/public_menu_url.dart';
import '../../shared/models/menu.dart';
import '../../theme/app_theme.dart';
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
    this.description,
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
  final String? description;

  String? _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    return DateFormat.yMMMd(locale == 'ar' ? 'ar' : 'en')
        .format(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = locale == 'ar';
    final logoUrl = menu.logo ?? '';
    final publicUrl = buildPublicMenuLinkUrl(menu.slug);
    final displayUrl = publicUrl.isNotEmpty ? publicUrl : menu.slug;
    final created = _formatDate(menu.createdAt);
    final updated = _formatDate(menu.updatedAt);
    final localizedDescription = isRtl
        ? (menu.descriptionAr ?? menu.descriptionEn)
        : (menu.descriptionEn ?? menu.descriptionAr);
    final cardDescription = description ?? localizedDescription;

    return Container(
      decoration: BoxDecoration(
        color: menu.isActive
            ? AppColors.background
            : const Color(0xFFFFFBEB).withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: menu.isActive
              ? AppColors.border.withValues(alpha: 0.85)
              : Colors.amber.withValues(alpha: 0.32),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
            spreadRadius: -2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                    children: [
                      _MenuLogoThumb(logoUrl: logoUrl),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              menu.localizedName(locale),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: isRtl
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            _StatusPill(
                              isActive: menu.isActive,
                              activeLabel: activeLabel,
                              inactiveLabel: pausedLabel,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _IconActionButton(
                  icon: menu.isActive
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: menu.isActive
                      ? Colors.amber.shade800
                      : AppColors.success,
                  backgroundColor: menu.isActive
                      ? Colors.amber.withValues(alpha: 0.12)
                      : AppColors.success.withValues(alpha: 0.12),
                  borderColor: menu.isActive
                      ? Colors.amber.withValues(alpha: 0.28)
                      : AppColors.success.withValues(alpha: 0.28),
                  loading: isToggling,
                  onTap: isBusy || isToggling ? null : onToggle,
                ),
                const SizedBox(width: 6),
                _IconActionButton(
                  icon: Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                  backgroundColor: AppColors.background,
                  borderColor: AppColors.border,
                  hoverColor: AppColors.error,
                  onTap: isBusy ? null : onDelete,
                ),
              ],
            ),
            if (cardDescription != null && cardDescription.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                cardDescription,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
            if (created != null || updated != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (created != null)
                    Expanded(
                      child: _DateMeta(
                        label: createdAtLabel,
                        value: created,
                      ),
                    ),
                  if (updated != null)
                    Expanded(
                      child: _DateMeta(
                        label: updatedAtLabel,
                        value: updated,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.language_rounded,
                  size: 13,
                  color: AppColors.textSubtle.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    displayUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: AppColors.textSubtle,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'monospace',
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: AppColors.border.withValues(alpha: 0.7)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _CompactPrimaryButton(
                    label: manageLabel,
                    icon: Icons.settings_outlined,
                    onTap: isBusy ? null : onManage,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CompactOutlineButton(
                    label: previewLabel,
                    icon: Icons.visibility_outlined,
                    onTap: isBusy ? null : onPreview,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateMeta extends StatelessWidget {
  const _DateMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 11,
              color: AppColors.textSubtle,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      color: AppColors.textSubtle,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
        ),
      ],
    );
  }
}

class _MenuLogoThumb extends StatelessWidget {
  const _MenuLogoThumb({required this.logoUrl});

  final String logoUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.9),
            blurRadius: 0,
            spreadRadius: 1,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl.isNotEmpty
          ? EnsNetworkImage(
              imageUrl: logoUrl,
              fit: BoxFit.cover,
              placeholder: const Icon(
                Icons.restaurant_rounded,
                color: AppColors.accentPurple,
                size: 22,
              ),
            )
          : const Icon(
              Icons.restaurant_rounded,
              color: AppColors.accentPurple,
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
    final bg = isActive
        ? AppColors.success.withValues(alpha: 0.1)
        : const Color(0xFFFEF3C7);
    final fg = isActive ? const Color(0xFF047857) : const Color(0xFFB45309);
    final dot = isActive ? AppColors.success : const Color(0xFFF59E0B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: dot),
          const SizedBox(width: 5),
          Text(
            isActive ? activeLabel : inactiveLabel,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: fg,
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
    this.hoverColor,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final bool loading;
  final Color? hoverColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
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
                    size: 18,
                    color: hoverColor ?? color,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CompactPrimaryButton extends StatelessWidget {
  const _CompactPrimaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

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
            gradient: onTap != null ? AppGradients.primaryButton : null,
            color: onTap == null ? AppColors.border : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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

class _CompactOutlineButton extends StatelessWidget {
  const _CompactOutlineButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
