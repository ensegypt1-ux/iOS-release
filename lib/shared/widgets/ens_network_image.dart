import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/images/ens_image_cache_manager.dart';
import '../../core/utils/resolve_asset_url.dart';
import '../../theme/app_theme.dart';

/// Persistent disk-cached network image for public Owner assets.
///
/// Resolves the URL once via [resolveAssetUrl]; that absolute URL is the
/// cache key (no timestamps, locale, or auth).
class EnsNetworkImage extends StatelessWidget {
  const EnsNetworkImage({
    super.key,
    required this.imageUrl,
    this.logoFallback,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.borderRadius,
    this.width,
    this.height,
    this.memCacheWidth,
    this.memCacheHeight,
  });

  final String? imageUrl;
  final String? logoFallback;
  final BoxFit fit;
  final Widget? placeholder;
  final BorderRadius? borderRadius;
  final double? width;
  final double? height;

  /// Optional explicit decode caps (device pixels). When null, derived from
  /// layout constraints × device pixel ratio.
  final int? memCacheWidth;
  final int? memCacheHeight;

  static const int _maxDecodePx = 2048;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveAssetUrl(imageUrl, logoFallback: logoFallback);
    final fallback = placeholder ?? _defaultPlaceholder(context);

    if (resolved == null || resolved.isEmpty) {
      return _wrap(fallback);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final memW =
            memCacheWidth ??
            _decodePx(
              explicit: width,
              constraint: constraints.maxWidth,
              dpr: dpr,
            );
        final memH =
            memCacheHeight ??
            _decodePx(
              explicit: height,
              constraint: constraints.maxHeight,
              dpr: dpr,
            );

        final child = CachedNetworkImage(
          imageUrl: resolved,
          cacheKey: resolved,
          cacheManager: EnsImageCacheManager.instance,
          fit: fit,
          width: width,
          height: height,
          memCacheWidth: memW,
          memCacheHeight: memH,
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          placeholder: (context, url) => _loadingPlaceholder(),
          errorWidget: (context, url, error) => fallback,
        );

        return _wrap(child);
      },
    );
  }

  Widget _wrap(Widget child) {
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return child;
  }

  static int? _decodePx({
    required double? explicit,
    required double constraint,
    required double dpr,
  }) {
    double? logical;
    if (explicit != null && explicit.isFinite && explicit > 0) {
      logical = explicit;
    } else if (constraint.isFinite && constraint > 0) {
      logical = constraint;
    }
    if (logical == null) return null;
    final px = (logical * dpr).round();
    if (px <= 0) return null;
    return px.clamp(1, _maxDecodePx);
  }

  Widget _loadingPlaceholder() {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.pageBackground),
        Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accentPurple.withValues(alpha: 0.7),
            ),
          ),
        ),
      ],
    );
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
