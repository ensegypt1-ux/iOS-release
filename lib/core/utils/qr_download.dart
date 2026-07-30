import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'qr_image_export.dart';
import 'styled_qr.dart';

/// Writes a styled QR PNG to a temp file (web `downloadStyledQrPng` equivalent).
Future<File?> writeQrPngFile({
  required String data,
  required String fileName,
  String? centerLogoUrl,
  double size = StyledQrStyles.exportPixelSize,
}) async {
  final bytes = await generateQrPngBytes(
    data: data,
    centerLogoUrl: centerLogoUrl,
    size: size,
  );
  if (bytes == null) return null;

  final safeName = fileName.endsWith('.png') ? fileName : '$fileName.png';
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$safeName');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

/// Mobile download flow: save PNG then open share sheet so user can save/share.
Future<void> shareQrPngFile(
  File file, {
  String? text,
  String? subject,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile(
          file.path,
          mimeType: 'image/png',
          name: file.uri.pathSegments.last,
        ),
      ],
      text: text,
      subject: subject,
    ),
  );
}
