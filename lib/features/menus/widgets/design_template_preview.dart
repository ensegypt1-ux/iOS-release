import 'package:flutter/material.dart';

import '../data/menu_templates.dart';
import 'design_color_utils.dart';

/// Auto-scrolling template preview — mirrors web `.auto-scroll-image` (10s loop).
class DesignTemplatePreview extends StatefulWidget {
  const DesignTemplatePreview({
    super.key,
    required this.template,
    this.height = 148,
    this.animate = true,
  });

  final MenuTemplateInfo template;
  final double height;
  final bool animate;

  @override
  State<DesignTemplatePreview> createState() => _DesignTemplatePreviewState();
}

class _DesignTemplatePreviewState extends State<DesignTemplatePreview>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _offsetAnim;

  @override
  void initState() {
    super.initState();
    if (widget.animate && !widget.template.hidePreviewImage) {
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
    final radius = BorderRadius.circular(14);

    if (widget.template.hidePreviewImage) {
      return ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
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

    final imageExtra = widget.height * 0.35;

    Widget image = Image.network(
      widget.template.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: widget.height + imageExtra,
      errorBuilder: (context, error, stackTrace) {
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradientFromHex(widget.template.colors),
          ),
          child: const Center(
            child: Icon(Icons.image_outlined, color: Colors.white70),
          ),
        );
      },
    );

    if (_offsetAnim != null) {
      image = AnimatedBuilder(
        animation: _offsetAnim!,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _offsetAnim!.value * (widget.height + imageExtra)),
            child: child,
          );
        },
        child: image,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: ColoredBox(
          color: const Color(0xFFF1F5F9),
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: widget.height + imageExtra,
            child: image,
          ),
        ),
      ),
    );
  }
}
