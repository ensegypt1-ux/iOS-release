import 'dart:convert';

import '../../config/env.dart';

/// Query param on public menu URLs encoded in QR codes (tracked as a scan).
const String kMenuQrEntryParam = 'src';
const String kMenuQrEntryValue = 'qr';

const String _defaultMenuHostSuffix = '.ensmenu.com';

/// Host suffix — mirrors web `NEXT_PUBLIC_MENU_URL` default.
String menuHostSuffix() {
  final fromEnv = kPublicMenuHostSuffix.trim();
  return fromEnv.isNotEmpty ? fromEnv : _defaultMenuHostSuffix;
}

/// Normalized slug for public URLs (empty / whitespace → fallback to [menuId]).
/// Mirrors `resolvePublicMenuSlug` in `ens-menu-main/src/lib/publicMenuUrl.ts`.
String resolvePublicMenuSlug(
  String? slug, [
  Object? menuId,
]) {
  final trimmed = slug?.trim();
  if (trimmed != null && trimmed.isNotEmpty) return trimmed;
  if (menuId != null) {
    final id = menuId.toString().trim();
    if (id.isNotEmpty) return id;
  }
  return '';
}

/// Mirrors web `buildPublicMenuBaseUrl`.
String buildPublicMenuBaseUrl(String? slug) {
  final normalized = resolvePublicMenuSlug(slug);
  if (normalized.isEmpty) return '';
  return 'https://$normalized${menuHostSuffix()}';
}

/// Encodes a query key/value like browser `URLSearchParams` (`+` for spaces).
String _urlSearchParamsComponent(String input) {
  final buffer = StringBuffer();
  for (final byte in utf8.encode(input)) {
    if (_isUrlSearchParamsUnescaped(byte)) {
      buffer.writeCharCode(byte);
    } else if (byte == 0x20) {
      buffer.write('+');
    } else {
      buffer
        ..write('%')
        ..write(byte.toRadixString(16).toUpperCase().padLeft(2, '0'));
    }
  }
  return buffer.toString();
}

bool _isUrlSearchParamsUnescaped(int byte) {
  return (byte >= 0x41 && byte <= 0x5A) ||
      (byte >= 0x61 && byte <= 0x7A) ||
      (byte >= 0x30 && byte <= 0x39) ||
      byte == 0x2D ||
      byte == 0x5F ||
      byte == 0x2E ||
      byte == 0x21 ||
      byte == 0x7E ||
      byte == 0x27 ||
      byte == 0x28 ||
      byte == 0x29 ||
      byte == 0x2A;
}

/// Mirrors web `appendQueryParams` (`URLSearchParams` insertion order).
String appendQueryParams(
  String baseUrl,
  Map<String, String?> params,
) {
  if (baseUrl.isEmpty) return '';
  final pairs = <String>[];
  for (final entry in params.entries) {
    final value = entry.value;
    if (value == null || value.isEmpty) continue;
    pairs.add(
      '${_urlSearchParamsComponent(entry.key)}=${_urlSearchParamsComponent(value)}',
    );
  }
  if (pairs.isEmpty) return baseUrl;
  final sep = baseUrl.contains('?') ? '&' : '?';
  return '$baseUrl$sep${pairs.join('&')}';
}

/// URL embedded in QR codes — includes `src=qr` for scan analytics.
/// Mirrors web `publicMenuQrUrl(slug, { table })`.
String publicMenuQrUrl(
  String? slug, {
  String? table,
}) {
  final base = buildPublicMenuBaseUrl(slug);
  return appendQueryParams(base, {
    kMenuQrEntryParam: kMenuQrEntryValue,
    'table': table,
  });
}

/// Convenience when slug may be empty and [menuId] is the fallback host label.
String publicMenuQrUrlForMenu({
  String? slug,
  Object? menuId,
  String? table,
}) {
  final publicSlug = resolvePublicMenuSlug(slug, menuId);
  if (publicSlug.isEmpty) return '';
  return publicMenuQrUrl(publicSlug, table: table);
}

/// Direct link to the menu (not counted as a QR scan).
/// Web dashboard uses protocol-relative `//`; mobile prefers [buildPublicMenuBaseUrl].
String publicMenuLinkUrl(String? slug) {
  final normalized = resolvePublicMenuSlug(slug);
  if (normalized.isEmpty) return '';
  return '//$normalized${menuHostSuffix()}';
}

/// Human-readable link shown in the app (`https://slug.suffix`).
String publicMenuLinkDisplayUrl(String? slug, {Object? menuId}) {
  return buildPublicMenuBaseUrl(resolvePublicMenuSlug(slug, menuId));
}

/// Table QR — mirrors web `tablePublicMenuUrl`.
String tablePublicMenuUrl(
  String? slug,
  String tableNumber,
) {
  return publicMenuQrUrl(slug, table: tableNumber);
}

/// Safe filename segment for table QR downloads (web `safeTableFilenameSegment`).
String safeTableFilenameSegment(String tableNumber) {
  final cleaned = tableNumber
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
      .trim();
  if (cleaned.isEmpty) return 'table';
  return cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned;
}

/// Ensures a URL can be opened on mobile (`//` → `https://`).
String ensureLaunchableMenuUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('//')) return 'https:$trimmed';
  return trimmed;
}

/// Central builder — mirrors dashboard `publicSlug` + `publicMenuQrUrl`.
class PublicMenuUrls {
  const PublicMenuUrls({
    required this.resolvedSlug,
    required this.linkUrl,
    required this.linkDisplayUrl,
    required this.qrUrl,
  });

  final String resolvedSlug;
  final String linkUrl;
  final String linkDisplayUrl;
  final String qrUrl;

  bool get hasUrls => resolvedSlug.isNotEmpty;

  factory PublicMenuUrls.forMenu({String? slug, int? menuId}) {
    final publicSlug = resolvePublicMenuSlug(slug, menuId);
    if (publicSlug.isEmpty) {
      return const PublicMenuUrls(
        resolvedSlug: '',
        linkUrl: '',
        linkDisplayUrl: '',
        qrUrl: '',
      );
    }

    final httpsUrl = buildPublicMenuBaseUrl(publicSlug);
    return PublicMenuUrls(
      resolvedSlug: publicSlug,
      linkUrl: httpsUrl,
      linkDisplayUrl: httpsUrl,
      qrUrl: publicMenuQrUrl(publicSlug),
    );
  }

  String tableQrUrl(String tableNumber) =>
      tablePublicMenuUrl(resolvedSlug, tableNumber);

  String tableQrFileName(String tableNumber) =>
      'table-${safeTableFilenameSegment(tableNumber)}-qr.png';

  String get menuQrFileName => 'menu-qr-$resolvedSlug.png';
}
