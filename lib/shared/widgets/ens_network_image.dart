import 'package:flutter/material.dart';

import '../../core/utils/resolve_asset_url.dart';
import '../../theme/app_theme.dart';

/// Cached-style network image with resolved upload URLs and clean placeholders.
class EnsNetworkImage extends StatelessWidget {
  const EnsNetworkImage({
    super.key,
    required this.imageUrl,
    this.logoFallback,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.borderRadius,
  });

  final String? imageUrl;
  final String? logoFallback;
  final BoxFit fit;
  final Widget? placeholder;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveAssetUrl(imageUrl, logoFallback: logoFallback);
    final fallback = placeholder ?? _defaultPlaceholder(context);

    Widget child;
    if (resolved == null || resolved.isEmpty) {
      child = fallback;
    } else {
      child = Image.network(
        resolved,
        fit: fit,
        gaplessPlayback: true,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: AppColors.pageBackground),
              Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accentPurple.withValues(alpha: 0.7),
                    value: progress.expectedTotalBytes != null
                        ? progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!
                        : null,
                  ),
                ),
              ),
            ],
          );
        },
        errorBuilder: (_, error, _) => fallback,
      );
    }

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  Widget _defaultPlaceholder(BuildContext context) {
    return Container(
      color: AppColors.pageBackground,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 28,
          color: AppColors.textSubtle.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}
