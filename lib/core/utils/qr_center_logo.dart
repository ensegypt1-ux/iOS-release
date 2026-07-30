import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../images/ens_image_cache_manager.dart';
import 'qr_image_export.dart';
import 'resolve_asset_url.dart';

/// Center logo rules — mirrors web dashboard `qrCenterLogoSrc`.
///
/// * Free plan: no center logo (`null`).
/// * Pro with menu logo: resolved absolute upload URL.
/// * Pro without menu logo: ENS default logo.
String? resolveQrCenterLogoUrl({
  required bool isFreePlan,
  String? menuLogoPath,
}) {
  if (isFreePlan) return null;

  final trimmed = menuLogoPath?.trim();
  if (trimmed != null && trimmed.isNotEmpty) {
    return resolveAssetUrl(trimmed) ?? kDefaultQrCenterLogoUrl;
  }
  return kDefaultQrCenterLogoUrl;
}

/// Disk-cached provider for on-screen QR embedded logos (full file bytes).
ImageProvider? qrCenterLogoProvider(String? logoUrl) {
  if (logoUrl == null || logoUrl.isEmpty) return null;
  return CachedNetworkImageProvider(
    logoUrl,
    cacheKey: logoUrl,
    cacheManager: EnsImageCacheManager.instance,
  );
}
