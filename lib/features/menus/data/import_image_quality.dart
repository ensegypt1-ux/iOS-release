import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Minimum shorter edge (px) before we warn about low resolution.
const int kImportMinImageEdgePx = 720;

/// Laplacian variance below this suggests a blurry image.
const double kImportBlurVarianceThreshold = 95;

enum ImportImageQualityIssue { lowResolution, blurry, possiblyCropped }

class ImportImageQualityReport {
  const ImportImageQualityReport({
    required this.width,
    required this.height,
    this.issues = const [],
  });

  final int width;
  final int height;
  final List<ImportImageQualityIssue> issues;

  bool get hasWarnings => issues.isNotEmpty;
}

Future<ImportImageQualityReport?> analyzeImportImageQuality(
  String filePath,
) async {
  if (kIsWeb) return null;
  try {
    final file = File(filePath);
    if (!file.existsSync()) return null;

    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 420);
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final width = image.width;
    final height = image.height;
    final issues = <ImportImageQualityIssue>[];

    final minEdge = math.min(width, height);
    if (minEdge < kImportMinImageEdgePx) {
      issues.add(ImportImageQualityIssue.lowResolution);
    }

    final blurScore = await _laplacianVariance(image);
    if (blurScore < kImportBlurVarianceThreshold) {
      issues.add(ImportImageQualityIssue.blurry);
    }

    final aspect = width / height;
    if (aspect > 2.4 ||
        aspect < 0.35 ||
        (height > width * 3.2 && minEdge < 960)) {
      issues.add(ImportImageQualityIssue.possiblyCropped);
    }

    image.dispose();
    return ImportImageQualityReport(
      width: width,
      height: height,
      issues: issues,
    );
  } catch (_) {
    return null;
  }
}

Future<double> _laplacianVariance(ui.Image image) async {
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (byteData == null) return double.infinity;

  final w = image.width;
  final h = image.height;
  if (w < 3 || h < 3) return 0;

  final pixels = byteData.buffer.asUint8List();
  final gray = List<double>.filled(w * h, 0);

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      gray[y * w + x] =
          pixels[i] * 0.299 + pixels[i + 1] * 0.587 + pixels[i + 2] * 0.114;
    }
  }

  final laplacian = <double>[];
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final c = gray[y * w + x];
      final lap =
          (gray[(y - 1) * w + x] +
                  gray[(y + 1) * w + x] +
                  gray[y * w + (x - 1)] +
                  gray[y * w + (x + 1)] -
                  4 * c)
              .abs();
      laplacian.add(lap);
    }
  }

  if (laplacian.isEmpty) return 0;

  final mean = laplacian.reduce((a, b) => a + b) / laplacian.length;
  var variance = 0.0;
  for (final v in laplacian) {
    final d = v - mean;
    variance += d * d;
  }
  return variance / laplacian.length;
}

String qualityIssueLabel(
  ImportImageQualityIssue issue,
  String Function(String key) t,
) {
  return switch (issue) {
    ImportImageQualityIssue.lowResolution => t('importQualityLowRes'),
    ImportImageQualityIssue.blurry => t('importQualityBlurry'),
    ImportImageQualityIssue.possiblyCropped => t('importQualityPartial'),
  };
}
