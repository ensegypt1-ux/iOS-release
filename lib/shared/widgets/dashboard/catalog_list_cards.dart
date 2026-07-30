import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../ens_network_image.dart';

/// Compact horizontal category row for catalog lists.
class CategoryListCard extends StatelessWidget {
  const CategoryListCard({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.isActive,
    required this.statusLabel,
    this.highlighted = false,
    this.updatedBadgeLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final String imageUrl;
  final bool isActive;
  final String statusLabel;
  final bool highlighted;
  final String? updatedBadgeLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? AppColors.accentPurple.withValues(alpha: 0.55)
        : AppColors.border.withValues(alpha: 0.75);
    final backgroundColor = highlighted
        ? AppColors.accentPurple.withValues(alpha: 0.04)
        : AppColors.background;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppColors.accentPurple.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(
                color: borderColor,
                width: highlighted ? 1.5 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  CatalogThumbnail(
                    imageUrl: imageUrl,
                    emptyIcon: Icons.category_outlined,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      height: 1.2,
                                    ),
                              ),
                            ),
                            if (updatedBadgeLabel != null &&
                                updatedBadgeLabel!.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentPurple.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  updatedBadgeLabel!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentPurple,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        CatalogStatusPill(
                          label: statusLabel,
                          isActive: isActive,
                        ),
                      ],
                    ),
                  ),
                  CatalogIconButton(
                    icon: Icons.edit_outlined,
                    onPressed: onEdit,
                  ),
                  const SizedBox(width: 4),
                  CatalogIconButton(
                    icon: Icons.delete_outline_rounded,
                    onPressed: onDelete,
                    destructive: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal product row for catalog lists.
class ItemListCard extends StatelessWidget {
  const ItemListCard({
    super.key,
    required this.name,
    required this.categoryName,
    required this.imageUrl,
    required this.isAvailable,
    required this.priceLabel,
    required this.statusLabel,
    this.originalPriceLabel,
    this.discountPercent,
    this.optionsLabel,
    this.highlighted = false,
    this.updatedBadgeLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final String? categoryName;
  final String imageUrl;
  final bool isAvailable;
  final String priceLabel;
  final String statusLabel;
  final String? originalPriceLabel;
  final int? discountPercent;
  final String? optionsLabel;
  final bool highlighted;
  final String? updatedBadgeLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlighted
        ? AppColors.accentPurple.withValues(alpha: 0.55)
        : AppColors.border.withValues(alpha: 0.75);
    final backgroundColor = highlighted
        ? AppColors.accentPurple.withValues(alpha: 0.04)
        : AppColors.background;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: AppColors.accentPurple.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(
                color: borderColor,
                width: highlighted ? 1.5 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CatalogThumbnail(
                    imageUrl: imageUrl,
                    emptyIcon: Icons.fastfood_outlined,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      height: 1.2,
                                    ),
                              ),
                            ),
                            if (updatedBadgeLabel != null &&
                                updatedBadgeLabel!.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accentPurple.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  updatedBadgeLabel!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accentPurple,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (categoryName != null &&
                            categoryName!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            categoryName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                        if (optionsLabel != null &&
                            optionsLabel!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            optionsLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 10,
                                  color: AppColors.textSubtle,
                                ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              child: Text(
                                priceLabel,
                                softWrap: true,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accentPurple,
                                    ),
                              ),
                            ),
                            if (originalPriceLabel != null) ...[
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  originalPriceLabel!,
                                  softWrap: true,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        fontSize: 10,
                                        decoration: TextDecoration.lineThrough,
                                        color: AppColors.textSubtle,
                                      ),
                                ),
                              ),
                            ],
                            if (discountPercent != null &&
                                discountPercent! > 0) ...[
                              const SizedBox(width: 4),
                              Text(
                                '-$discountPercent%',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            CatalogStatusPill(
                              label: statusLabel,
                              isActive: isAvailable,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  CatalogIconButton(
                    icon: Icons.edit_outlined,
                    onPressed: onEdit,
                  ),
                  const SizedBox(width: 4),
                  CatalogIconButton(
                    icon: Icons.delete_outline_rounded,
                    onPressed: onDelete,
                    destructive: true,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CatalogThumbnail extends StatelessWidget {
  const CatalogThumbnail({
    super.key,
    required this.imageUrl,
    required this.emptyIcon,
    this.size = 52,
  });

  final String imageUrl;
  final IconData emptyIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: size,
        height: size,
        child: imageUrl.isNotEmpty
            ? EnsNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                width: size,
                height: size,
                placeholder: _EmptyThumbnail(icon: emptyIcon),
              )
            : _EmptyThumbnail(icon: emptyIcon),
      ),
    );
  }
}

class _EmptyThumbnail extends StatelessWidget {
  const _EmptyThumbnail({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.pageBackground,
      child: Center(child: Icon(icon, size: 18, color: AppColors.textSubtle)),
    );
  }
}

class CatalogStatusPill extends StatelessWidget {
  const CatalogStatusPill({
    super.key,
    required this.label,
    required this.isActive,
  });

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final bg = isActive
        ? AppColors.success.withValues(alpha: 0.1)
        : const Color(0xFFFEF3C7);
    final fg = isActive ? const Color(0xFF047857) : const Color(0xFFB45309);
    final dot = isActive ? AppColors.success : const Color(0xFFF59E0B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 5, color: dot),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class CatalogIconButton extends StatelessWidget {
  const CatalogIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final iconColor = destructive ? AppColors.error : AppColors.textSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 16, color: iconColor),
        ),
      ),
    );
  }
}
