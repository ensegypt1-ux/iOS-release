import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../images/ens_image_cache_manager.dart';
import 'styled_qr.dart';

/// Default ENS center logo (web `DEFAULT_QR_CENTER_LOGO` → `/ENSd.png`).
const kDefaultQrCenterLogoUrl = 'https://ensmenu.com/ENSd.png';

/// Loads a public remote image at **full resolution** via the shared disk cache.
/// Used for QR PNG export — does not downscale decode size.
Future<ui.Image?> loadNetworkUiImage(String url) async {
  if (url.isEmpty) return null;
  try {
    final file = await EnsImageCacheManager.instance.getSingleFile(url);
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  }
}

Future<ui.Image?> _resolveEmbeddedImage(String? centerLogoUrl) async {
  if (centerLogoUrl == null || centerLogoUrl.isEmpty) return null;
  final loaded = await loadNetworkUiImage(centerLogoUrl);
  if (loaded != null) return loaded;
  if (centerLogoUrl != kDefaultQrCenterLogoUrl) {
    return loadNetworkUiImage(kDefaultQrCenterLogoUrl);
  }
  return null;
}

Future<Uint8List?> generateQrPngBytes({
  required String data,
  String? centerLogoUrl,
  double size = StyledQrStyles.exportPixelSize,
}) async {
  if (data.isEmpty) return null;

  final embedded = await _resolveEmbeddedImage(centerLogoUrl);
  final logoSize = size * StyledQrStyles.logoFraction;

  final painter = QrPainter(
    data: data,
    version: QrVersions.auto,
    errorCorrectionLevel: QrErrorCorrectLevel.H,
    gapless: true,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: StyledQrStyles.moduleColor,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.circle,
      color: StyledQrStyles.moduleColor,
    ),
    embeddedImage: embedded,
    embeddedImageStyle: QrEmbeddedImageStyle(
      size: Size(logoSize, logoSize),
    ),
  );

  final picData = await painter.toImageData(
    size,
    format: ui.ImageByteFormat.png,
  );
  return picData?.buffer.asUint8List();
}
