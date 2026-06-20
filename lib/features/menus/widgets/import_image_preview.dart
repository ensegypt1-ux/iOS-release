import 'dart:io';

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

/// Full-menu preview with [BoxFit.contain], pinch-zoom, and pan — no auto-crop.
class ImportImagePreview extends StatefulWidget {
  const ImportImagePreview({
    super.key,
    required this.imagePath,
    this.maxHeightFraction = 0.62,
    this.minHeight = 220,
    this.showZoomHint = true,
    this.zoomHint,
    this.onRemove,
    this.removeLabel,
  });

  final String imagePath;
  final double maxHeightFraction;
  final double minHeight;
  final bool showZoomHint;
  final String? zoomHint;
  final VoidCallback? onRemove;
  final String? removeLabel;

  @override
  State<ImportImagePreview> createState() => _ImportImagePreviewState();
}

class _ImportImagePreviewState extends State<ImportImagePreview> {
  double? _aspectRatio;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolveAspectRatio();
  }

  @override
  void didUpdateWidget(covariant ImportImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath) {
      _resolveAspectRatio();
    }
  }

  Future<void> _resolveAspectRatio() async {
    setState(() => _loading = true);
    try {
      final file = File(widget.imagePath);
      if (!file.existsSync()) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final image = Image.file(file);
      final stream = image.image.resolve(const ImageConfiguration());
      stream.addListener(
        ImageStreamListener((info, _) {
          if (!mounted) return;
          final w = info.image.width.toDouble();
          final h = info.image.height.toDouble();
          setState(() {
            _aspectRatio = h > 0 ? w / h : 1;
            _loading = false;
          });
        }, onError: (_, _) {
          if (mounted) setState(() => _loading = false);
        }),
      );
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _previewHeight(double maxWidth, double screenHeight) {
    final ratio = _aspectRatio ?? 0.75;
    final natural = maxWidth / ratio;
    final cap = screenHeight * widget.maxHeightFraction;
    return natural.clamp(widget.minHeight, cap);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final height = _loading
            ? widget.minHeight
            : _previewHeight(maxWidth, screenHeight);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _loading
                  ? const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: InteractiveViewer(
                            minScale: 1,
                            maxScale: 4,
                            panEnabled: true,
                            scaleEnabled: true,
                            boundaryMargin: const EdgeInsets.all(48),
                            child: Center(
                              child: Image.file(
                                File(widget.imagePath),
                                fit: BoxFit.contain,
                                width: maxWidth,
                                height: height,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ),
                        ),
                        if (widget.onRemove != null)
                          PositionedDirectional(
                            top: 10,
                            end: 10,
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.52),
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: IconButton(
                                onPressed: widget.onRemove,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                tooltip: widget.removeLabel,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            if (widget.showZoomHint && !_loading && widget.zoomHint != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.zoomHint!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSubtle.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
