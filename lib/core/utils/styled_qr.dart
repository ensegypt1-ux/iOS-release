import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'qr_center_logo.dart';

/// Visual settings aligned with web `styledQr.ts` / `qr-code-styling`.
abstract final class StyledQrStyles {
  static const double logoFraction = 0.32;
  static const double exportPixelSize = 640;
  static const double renderPixelSize = 400;
  static const Color moduleColor = Color(0xFF111111);
  static const Color backgroundColor = Colors.white;
}

/// On-screen QR — same encoding/styling as exported PNGs.
class StyledQrView extends StatelessWidget {
  const StyledQrView({
    super.key,
    required this.data,
    required this.size,
    this.centerLogoUrl,
  });

  final String data;
  final double size;
  final String? centerLogoUrl;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: const Icon(Icons.qr_code_2_rounded),
      );
    }

    final logoSize = size * StyledQrStyles.logoFraction;
    final embedded = qrCenterLogoProvider(centerLogoUrl);

    return QrImageView(
      data: data,
      size: size,
      padding: EdgeInsets.all((size * 0.035).clamp(6, 16)),
      backgroundColor: StyledQrStyles.backgroundColor,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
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
  }
}
