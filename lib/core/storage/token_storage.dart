import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../auth/owner_auth_method.dart';

class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _cachedUserKey = 'cached_auth_user_json';
  /// Single-key pair write so access + refresh are applied together on read paths
  /// that prefer the coordinated blob (falls back to legacy keys).
  static const _tokenPairKey = 'auth_token_pair_json';
  static const _authMethodKey = 'owner_auth_method';

  final FlutterSecureStorage _storage;

  Future<String?> getAccessToken() async {
    final pair = await _readTokenPair();
    if (pair != null) return pair.accessToken;
    return _storage.read(key: _accessKey);
  }

  Future<String?> getRefreshToken() async {
    final pair = await _readTokenPair();
    if (pair != null) return pair.refreshToken;
    return _storage.read(key: _refreshKey);
  }

  /// Persist access + refresh as one coordinated operation.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final pairJson = jsonEncode({
      'accessToken': accessToken,
      'refreshToken': refreshToken,
    });
    await _storage.write(key: _tokenPairKey, value: pairJson);
    // Keep legacy keys in sync for any older readers / debugging.
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  Future<_TokenPair?> _readTokenPair() async {
    final raw = await _storage.read(key: _tokenPairKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final access = decoded['accessToken']?.toString();
      final refresh = decoded['refreshToken']?.toString();
      if (access == null ||
          access.isEmpty ||
          refresh == null ||
          refresh.isEmpty) {
        return null;
      }
      return _TokenPair(accessToken: access, refreshToken: refresh);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAuthMethod(OwnerAuthMethod method) async {
    await _storage.write(key: _authMethodKey, value: method.storageValue);
  }

  Future<OwnerAuthMethod?> readAuthMethod() async {
    final raw = await _storage.read(key: _authMethodKey);
    return OwnerAuthMethod.tryParse(raw);
  }

  Future<void> saveCachedUserJson(Map<String, dynamic> userJson) async {
    await _storage.write(key: _cachedUserKey, value: jsonEncode(userJson));
  }

  Future<Map<String, dynamic>?> readCachedUserJson() async {
    final raw = await _storage.read(key: _cachedUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _tokenPairKey);
    await _storage.delete(key: _cachedUserKey);
    await _storage.delete(key: _authMethodKey);
  }
}

class _TokenPair {
  const _TokenPair({required this.accessToken, required this.refreshToken});
  final String accessToken;
  final String refreshToken;
}
