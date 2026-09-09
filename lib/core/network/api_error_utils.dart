import 'package:dio/dio.dart';

import 'api_exception.dart';

const _tokenExpiredAr = 'انتهت صلاحية الرمز';
const _tokenExpiredEn = 'token expired';

/// Markers for API-key / gateway credential failures — never treat as JWT expiry.
const _apiKeyFailureMarkers = <String>[
  'no token provided',
  'invalid token format',
  'failed to decrypt',
  'api key',
  'x-api-key',
];

/// Confirmed refresh-token rejection from Express `/auth/refresh` (401).
/// Do NOT include generic "failed to refresh token" (HTTP 500).
const _refreshRejectedMarkers = <String>[
  'invalid or expired refresh token',
  'refresh token has been revoked',
  'refresh token is required',
  'no refresh token',
];

Map<String, dynamic>? _unwrapPayload(dynamic data) {
  if (data is! Map) return null;
  final map = Map<String, dynamic>.from(data);
  final nested = map['message'];
  if (nested is Map) return Map<String, dynamic>.from(nested);
  return map;
}

String? _field(Map<String, dynamic> payload, String key) {
  final value = payload[key]?.toString().trim();
  if (value == null || value.isEmpty) return null;
  return value;
}

bool _matchesApiKeyFailure(String value) {
  final lower = value.toLowerCase();
  return _apiKeyFailureMarkers.any(lower.contains);
}

bool _isExactAccessTokenExpiredText(String value) {
  final lower = value.toLowerCase().trim();
  if (_matchesApiKeyFailure(lower)) return false;
  if (lower == _tokenExpiredEn ||
      lower == 'jwt expired' ||
      lower == 'access token expired') {
    return true;
  }
  if (value.trim() == _tokenExpiredAr) return true;
  return false;
}

/// Only genuine access-token expiry codes (refreshable).
bool _codeIndicatesAccessTokenExpired(String? code) {
  if (code == null || code.isEmpty) return false;
  final value = code.toLowerCase().trim();
  return value == 'token_expired' ||
      value == 'jwt_expired' ||
      value == 'access_token_expired';
}

/// Gateway rejected the access token for non-expiry reasons (do not refresh).
bool responseBodyIndicatesAuthInvalidToken(dynamic data) {
  final payload = _unwrapPayload(data);
  if (payload == null) return false;
  final code = (_field(payload, 'code') ?? _field(payload, 'errorType'))
      ?.toLowerCase();
  return code == 'auth_invalid_token' ||
      code == 'auth_invalid_payload' ||
      code == 'auth_misconfigured' ||
      code == 'auth_required';
}

bool responseBodyIndicatesAuthMisconfigured(dynamic data) {
  final payload = _unwrapPayload(data);
  if (payload == null) return false;
  final code = (_field(payload, 'code') ?? _field(payload, 'errorType'))
      ?.toLowerCase();
  return code == 'auth_misconfigured';
}

/// True when the response body clearly means Bearer access-token expiry.
bool responseBodyIndicatesAccessTokenExpired(dynamic data) {
  final payload = _unwrapPayload(data);
  if (payload == null) return false;

  // Never treat gateway signature/config failures as expiry.
  if (responseBodyIndicatesAuthInvalidToken(data) ||
      responseBodyIndicatesAuthMisconfigured(data)) {
    return false;
  }

  final code = _field(payload, 'code') ?? _field(payload, 'errorType');
  if (_codeIndicatesAccessTokenExpired(code)) return true;

  final candidates = <String?>[
    _field(payload, 'errorEn'),
    _field(payload, 'error'),
    _field(payload, 'message'),
    _field(payload, 'errorAr'),
  ];

  for (final raw in candidates) {
    if (raw == null) continue;
    if (_matchesApiKeyFailure(raw)) return false;
    if (_isExactAccessTokenExpiredText(raw)) return true;
  }
  return false;
}

/// Express plan gates answer 403 with `PRO_REQUIRED` (`requireProPlan`) or
/// `PLAN_CAPABILITY_REQUIRED` (`requirePlanCapability`). `capability_denied` is
/// the normalized type the api client throws.
const _capabilityDeniedCodes = <String>[
  'pro_required',
  'plan_capability_required',
  'capability_denied',
];

bool responseBodyIndicatesCapabilityDenied(dynamic data) {
  final payload = _unwrapPayload(data);
  if (payload == null) return false;
  final code = (_field(payload, 'code') ?? _field(payload, 'errorType'))
      ?.toLowerCase();
  if (code == null) return false;
  return _capabilityDeniedCodes.contains(code);
}

/// True when the plan — not the session — denied the request, so screens show
/// their existing locked state instead of a generic failure.
bool isCapabilityDeniedError(Object error) {
  if (error is ApiException) {
    if (error.statusCode != 403) return false;
    final type = error.errorType?.toLowerCase().trim();
    return type != null && _capabilityDeniedCodes.contains(type);
  }
  if (error is DioException) {
    if (error.response?.statusCode != 403) return false;
    return responseBodyIndicatesCapabilityDenied(error.response?.data);
  }
  return false;
}

/// Access token expired (refreshable). Not every 401/405.
bool isAccessTokenExpiredDio(DioException error) {
  if (error.error is SessionExpiredException) return true;

  final status = error.response?.statusCode;
  if (status != 401 && status != 405) return false;

  return responseBodyIndicatesAccessTokenExpired(error.response?.data);
}

/// Backward-compatible alias used by existing call sites.
bool isSessionExpiredDio(DioException error) => isAccessTokenExpiredDio(error);

bool isSessionExpiredError(Object error) {
  if (error is SessionExpiredException) return true;
  if (error is ApiException) return error.isSessionExpired;
  if (error is DioException) return isAccessTokenExpiredDio(error);
  return false;
}

bool responseIndicatesRefreshRejected(dynamic data, int? statusCode) {
  // Only confirmed invalid/revoked refresh tokens (typically HTTP 401).
  // Generic HTTP 500 "Failed to refresh token" must NOT clear the session.
  if (statusCode != null && statusCode != 401 && statusCode != 400) {
    return false;
  }

  // Gateway access-token failures are not dead refresh tokens.
  if (responseBodyIndicatesAuthInvalidToken(data) ||
      responseBodyIndicatesAuthMisconfigured(data)) {
    return false;
  }

  // Access-token expiry text on the refresh call is not a dead refresh token.
  if (responseBodyIndicatesAccessTokenExpired(data)) {
    return false;
  }

  final payload = _unwrapPayload(data);

  if (payload != null) {
    final code = (_field(payload, 'code') ?? _field(payload, 'errorType'))
        ?.toLowerCase();
    if (code == 'refresh_token_invalid' ||
        code == 'refresh_token_revoked' ||
        code == 'invalid_refresh_token' ||
        code == 'invalidrefreshtoken' ||
        code == 'refreshtokenrevoked' ||
        code == 'refreshtokenrequired') {
      return true;
    }

    final candidates = <String?>[
      _field(payload, 'errorEn'),
      _field(payload, 'error'),
      _field(payload, 'message'),
      _field(payload, 'errorAr'),
    ];
    for (final raw in candidates) {
      if (raw == null) continue;
      final lower = raw.toLowerCase();
      if (_refreshRejectedMarkers.any(lower.contains)) return true;
    }
  }

  // Do not treat every HTTP 401 as a dead refresh token (e.g. AUTH_INVALID_TOKEN).
  return false;
}

/// True when the failure means the refresh token is dead (logout), not a transport blip.
bool isAuthoritativeAuthFailure(Object error) {
  if (error is SessionExpiredException) return true;
  if (error is ApiException) {
    final type = error.errorType?.toLowerCase().trim();
    if (type == 'auth_invalid_token' ||
        type == 'auth_invalid_payload' ||
        type == 'auth_misconfigured' ||
        type == 'auth_required') {
      return false;
    }
    if (type == 'session_expired') return true;
    if (error.message.toLowerCase().contains('no refresh token')) return true;
    return responseIndicatesRefreshRejected({
      'error': error.message,
      'code': error.errorType,
    }, error.statusCode);
  }
  if (error is DioException) {
    if (error.error is SessionExpiredException) return true;
    if (isTransportNetworkFailure(error)) return false;
    if (error.type != DioExceptionType.badResponse &&
        error.type != DioExceptionType.unknown) {
      return false;
    }
    return responseIndicatesRefreshRejected(
      error.response?.data,
      error.response?.statusCode,
    );
  }
  return false;
}

bool isTransportNetworkFailure(Object error) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.unknown:
        return error.response == null;
      default:
        return false;
    }
  }
  if (error is ApiException) {
    return error.statusCode == null &&
        error.errorType != 'session_expired' &&
        !error.isSessionExpired;
  }
  return false;
}

String apiErrorMessage(Object error, String locale) {
  if (error is SessionExpiredException) {
    return error.messageFor(locale);
  }
  if (error is ApiException) {
    return error.message;
  }
  if (error is DioException) {
    final inner = error.error;
    if (inner is SessionExpiredException) {
      return inner.messageFor(locale);
    }
    if (inner is ApiException) {
      return inner.message;
    }
  }
  return error.toString();
}
