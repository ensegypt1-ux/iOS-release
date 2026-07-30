import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Development-only Google ID token checks (fingerprint + iat/exp).
///
/// Never logs the raw token or full JWT claims payload.
class GoogleIdTokenDevDiagnostics {
  GoogleIdTokenDevDiagnostics._();

  static String? _previousFingerprint;
  static int? _previousIat;
  static int? _previousExp;

  /// Records a one-way fingerprint and compares with the previous attempt.
  static void recordAttempt(String? idToken) {
    if (!kDebugMode) return;
    final token = idToken?.trim();
    if (token == null || token.isEmpty) return;

    final fingerprint = sha256.convert(utf8.encode(token)).toString().substring(0, 16);
    final claims = _unsafeDecodeClaims(token);
    final iat = _asInt(claims['iat']);
    final exp = _asInt(claims['exp']);

    final previousFp = _previousFingerprint;
    if (previousFp == null) {
      debugPrint(
        '[GoogleAuthDev] idToken fp=$fingerprint iat=$iat exp=$exp (first attempt)',
      );
    } else {
      final fpChanged = fingerprint != previousFp;
      final newerIat =
          iat != null && _previousIat != null && iat > _previousIat!;
      final newerExp =
          exp != null && _previousExp != null && exp > _previousExp!;
      debugPrint(
        '[GoogleAuthDev] idToken fp=$fingerprint iat=$iat exp=$exp '
        'fpChanged=$fpChanged newerIat=$newerIat newerExp=$newerExp',
      );
    }

    _previousFingerprint = fingerprint;
    _previousIat = iat;
    _previousExp = exp;
  }

  static Map<String, dynamic> _unsafeDecodeClaims(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length < 2) return const {};
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final json = jsonDecode(decoded);
      if (json is Map<String, dynamic>) return json;
      if (json is Map) return Map<String, dynamic>.from(json);
    } catch (_) {}
    return const {};
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }
}
