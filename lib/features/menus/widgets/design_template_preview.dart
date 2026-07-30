import 'package:flutter/material.dart';

import '../../../shared/widgets/ens_network_image.dart';
import '../data/menu_templates.dart';
import 'design_color_utils.dart';

/// Template preview image.
///
/// Design cards use [BoxFit.contain] inside a responsive aspect box so the
/// full screenshot stays visible. Compact thumbs (e.g. home dashboard) may
/// still pass a fixed [height] with [BoxFit.cover].
///
/// Auto-scroll (cover + vertical pan) mirrors web `.auto-scroll-image` and is
/// only used when [fit] is [BoxFit.cover] and [animate] is true.
class DesignTemplatePreview extends StatefulWidget {
  const DesignTemplatePreview({
    super.key,
    required this.template,
    this.height,
    this.animate = true,
    this.fit = BoxFit.cover,
    this.borderRadius = 14,
  });

  /// Measured size of current `/images/temp/*.webp` preview screenshots.
  static const double previewAssetWidth = 1363;
  static const double previewAssetHeight = 2196;

  /// width / height of the preview assets (~0.621).
  static const double previewAspectRatio =
      previewAssetWidth / previewAssetHeight;

  final MenuTemplateInfo template;

  /// When set, forces a fixed viewport height (legacy thumb / cover scroll).
  /// When null, expands to fill the parent (responsive Design cards).
  final double? height;

  final bool animate;
  final BoxFit fit;
  final double borderRadius;

  @override
  State<DesignTemplatePreview> createState() => _DesignTemplatePreviewState();
}

class _DesignTemplatePreviewState extends State<DesignTemplatePreview>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _offsetAnim;

  bool get _usesCoverScroll =>
      widget.animate &&
      widget.fit == BoxFit.cover &&
      !widget.template.hidePreviewImage &&
      widget.height != null;

  @override
  void initState() {
    super.initState();
    if (_usesCoverScroll) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(seconds: 10),
      )..repeat(reverse: true);
      _offsetAnim = Tween<double>(begin: 0, end: -0.35).animate(
        CurvedAnimation(parent: _controller!, curve: Curves.linear),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);

    if (widget.template.hidePreviewImage) {
      return ClipRRect(
        borderRadius: radius,
        child: _bounded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: gradientFromHex(widget.template.colors),
            ),
            child: Container(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
        ),
      );
    }

    if (_usesCoverScroll) {
      return _buildCoverScrollPreview(radius);
    }

    return ClipRRect(
      borderRadius: radius,
      child: _bounded(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            return ColoredBox(
              color: const Color(0xFFF1F5F9),
              child: EnsNetworkImage(
                imageUrl: widget.template.imageUrl,
                fit: widget.fit,
                width: w.isFinite ? w : null,
                height: h.isFinite ? h : null,
                placeholder: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: gradientFromHex(widget.template.colors),
                  ),
                  child: const Center(
                    child: Icon(Icons.image_outlined, color: Colors.white70),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCoverScrollPreview(BorderRadius radius) {
    final height = widget.height!;
    final imageExtra = height * 0.35;

    Widget image = EnsNetworkImage(
      imageUrl: widget.template.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: height + imageExtra,
      placeholder: DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradientFromHex(widget.template.colors),
        ),
        child: const Center(
          child: Icon(Icons.image_outlined, color: Colors.white70),
        ),
      ),
    );

    if (_offsetAnim != null) {
      image = AnimatedBuilder(
        animation: _offsetAnim!,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _offsetAnim!.value * (height + imageExtra)),
            child: child,
          );
        },
        child: image,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(
          color: const Color(0xFFF1F5F9),
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: height + imageExtra,
            child: image,
          ),
        ),
      ),
    );
  }

  Widget _bounded({required Widget child}) {
    final height = widget.height;
    if (height != null) {
      return SizedBox(
        height: height,
        width: double.infinity,
        child: child,
      );
    }
    return SizedBox.expand(child: child);
  }
}
