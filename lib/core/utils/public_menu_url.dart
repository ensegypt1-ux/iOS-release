import '../../config/env.dart';

/// Direct link to the menu (not counted as a QR scan).
String buildPublicMenuLinkUrl(String slug) {
  final normalized = slug.trim();
  if (normalized.isEmpty) return '';
  return 'https://$normalized$kPublicMenuHostSuffix';
}

/// URL embedded in QR codes — includes `src=qr` for scan analytics (web parity).
String buildPublicMenuQrUrl(String slug) {
  final base = buildPublicMenuLinkUrl(slug);
  if (base.isEmpty) return '';
  return '$base?src=qr';
}

/// Table QR URL — mirrors web `tablePublicMenuUrl` / `publicMenuQrUrl({ table })`.
String buildTableQrUrl(String slug, String tableNumber) {
  final base = buildPublicMenuQrUrl(slug);
  if (base.isEmpty || tableNumber.trim().isEmpty) return base;
  final encoded = Uri.encodeQueryComponent(tableNumber.trim());
  return '$base&table=$encoded';
}
