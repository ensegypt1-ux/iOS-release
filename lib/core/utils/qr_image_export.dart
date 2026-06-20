import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Default ENS center logo (web `DEFAULT_QR_CENTER_LOGO`).
const kDefaultQrCenterLogoUrl = 'https://ensmenu.com/ENSd.png';

Future<ui.Image?> loadNetworkUiImage(String url) async {
  if (url.isEmpty) return null;
  try {
    final provider = NetworkImage(url);
    final completer = Completer<ImageInfo>();
    final stream = provider.resolve(const ImageConfiguration());
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        completer.complete(info);
      },
      onError: (error, stackTrace) {
        stream.removeListener(listener);
        completer.completeError(error, stackTrace);
      },
    );
    stream.addListener(listener);
    final info = await completer.future;
    return info.image;
  } catch (_) {
    return null;
  }
}

Future<Uint8List?> generateQrPngBytes({
  required String data,
  String? centerLogoUrl,
  double size = 1024,
}) async {
  if (data.isEmpty) return null;

  ui.Image? embedded;
  if (centerLogoUrl != null && centerLogoUrl.isNotEmpty) {
    embedded = await loadNetworkUiImage(centerLogoUrl);
  }

  final painter = QrPainter(
    data: data,
    version: QrVersions.auto,
    errorCorrectionLevel: QrErrorCorrectLevel.H,
    gapless: true,
    embeddedImage: embedded,
    embeddedImageStyle: const QrEmbeddedImageStyle(
      size: Size(96, 96),
    ),
  );

  final picData = await painter.toImageData(
    size,
    format: ui.ImageByteFormat.png,
  );
  return picData?.buffer.asUint8List();
}
