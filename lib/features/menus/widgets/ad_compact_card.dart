import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/resolve_asset_url.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/ens_network_image.dart';
import '../../../theme/app_theme.dart';
import '../data/ads_repository.dart';

class AdCompactCard extends StatelessWidget {
  const AdCompactCard({
    super.key,
    required this.ad,
    required this.title,
    required this.s,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuAd ad;
  final String title;
  final AppStrings s;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final active = ad.isActive;
    final inGrid = catalogListColumnCount(context) > 1;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? AppColors.border : Colors.amber.shade200,
        ),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (inGrid)
            Expanded(child: _AdImage(ad: ad, active: active, s: s))
          else
            _AdImage(
              ad: ad,
              active: active,
              s: s,
              height: adCardImageHeight(context),
            ),
          _AdCardFooter(
            ad: ad,
            title: title,
            s: s,
            compact: inGrid,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }
}

class _AdImage extends StatelessWidget {
  const _AdImage({
    required this.ad,
    required this.active,
    required this.s,
    this.height,
  });

  final MenuAd ad;
  final bool active;
  final AppStrings s;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final image = ad.imageUrl.isNotEmpty
        ? EnsNetworkImage(
            imageUrl: resolveAssetUrl(ad.imageUrl),
            fit: BoxFit.cover,
          )
        : ColoredBox(
            color: AppColors.pageBackground,
            child: Icon(
              Icons.image_outlined,
              color: AppColors.textSubtle,
              size: 36,
            ),
          );

    final stack = Stack(
      fit: StackFit.expand,
      children: [
        image,
        Positioned(
          top: 8,
          right: 8,
          child: _StatusBadge(
            label: active ? s.t('adStatusActive') : s.t('adStatusInactive'),
            active: active,
          ),
        ),
      ],
    );

    if (height != null) {
      return SizedBox(height: height, width: double.infinity, child: stack);
    }
    return stack;
  }
}

class _AdCardFooter extends StatelessWidget {
  const _AdCardFooter({
    required this.ad,
    required this.title,
    required this.s,
    required this.compact,
    required this.onEdit,
    required this.onDelete,
  });

  final MenuAd ad;
  final String title;
  final AppStrings s;
  final bool compact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, compact ? 8 : 10, 4, compact ? 8 : 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 13 : 14,
                  ),
                ),
                if (!compact && ad.linkUrl?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    ad.linkUrl!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, size: compact ? 18 : 20),
            visualDensity: VisualDensity.compact,
            onPressed: onEdit,
            tooltip: s.t('edit'),
          ),
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              size: compact ? 18 : 20,
              color: AppColors.error,
            ),
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            tooltip: s.t('delete'),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AdsEmptyState extends StatelessWidget {
  const AdsEmptyState({
    super.key,
    required this.message,
    this.addLabel,
    this.onAdd,
  });

  final String message;
  final String? addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.campaign_outlined, size: 48, color: AppColors.textSubtle),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onAdd != null && addLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(addLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
