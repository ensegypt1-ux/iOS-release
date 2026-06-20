import '../../config/env.dart';

const _remoteUploadHost = 'https://ensapi.ensbot.net';
const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

/// Host used to serve /uploads/* images in the mobile app.
/// Prefer ASSET_PUBLIC_BASE_URL (matches gateway ASSET_PUBLIC_BASE_URL).
String get uploadAssetHost {
  final configured = kAssetPublicBaseUrl.trim();
  if (configured.isNotEmpty) {
    return configured.replaceAll(RegExp(r'/api/?$'), '').replaceAll(RegExp(r'/+$'), '');
  }

  final base = kApiBaseUrl.replaceAll(RegExp(r'/api/?$'), '').replaceAll(RegExp(r'/+$'), '');
  if (base.isEmpty) return _remoteUploadHost;
  try {
    final host = Uri.parse(base).host;
    if (_localHosts.contains(host)) return _remoteUploadHost;
  } catch (_) {}
  return base;
}

/// API origin without `/api` suffix — used for legacy fallbacks only.
String get apiAssetHost => uploadAssetHost;

String? _resolveUploadsPath(String trimmed, String baseHost) {
  final index = trimmed.indexOf('/uploads/');
  if (index == -1) return null;
  final uploadsPath = trimmed.substring(index);
  final serveHost = _isLocalHost(baseHost) ? _remoteUploadHost : baseHost;
  return '$serveHost$uploadsPath';
}

bool _isLocalHost(String hostOrUrl) {
  if (hostOrUrl.isEmpty) return true;
  try {
    final uri = hostOrUrl.contains('://')
        ? Uri.parse(hostOrUrl)
        : Uri.parse('http://$hostOrUrl');
    return _localHosts.contains(uri.host);
  } catch (_) {
    final hostname =
        hostOrUrl.replaceFirst(RegExp(r'^https?://'), '').split('/').first.split(':').first;
    return _localHosts.contains(hostname);
  }
}

bool _isRemoteUploadUrl(String url) {
  if (!url.contains('/uploads/')) return false;
  if (!url.startsWith('http://') && !url.startsWith('https://')) return false;
  try {
    return !_isLocalHost(Uri.parse(url).origin);
  } catch (_) {
    return false;
  }
}

/// Resolves menu/category/item/ad image URLs for mobile display.
/// Handles relative `/uploads/...`, localhost dev URLs, and absolute CDN URLs.
String? resolveAssetUrl(String? src, {String? logoFallback}) {
  final trimmed = src?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    final logo = logoFallback?.trim();
    if (logo != null && logo.isNotEmpty) {
      return resolveAssetUrl(logo);
    }
    return null;
  }

  if (trimmed.startsWith('data:')) return trimmed;

  final host = uploadAssetHost;

  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    if (_isRemoteUploadUrl(trimmed) || trimmed.contains('pexels.com')) {
      return trimmed;
    }
    return _resolveUploadsPath(trimmed, host) ?? trimmed;
  }

  if (trimmed.startsWith(host)) return trimmed;

  final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  if (path.contains('/uploads/')) {
    return '$host$path';
  }

  return '$host$path';
}
