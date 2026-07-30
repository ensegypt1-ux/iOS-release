class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errorType,
    this.details,
  });

  final String message;
  final int? statusCode;
  final String? errorType;
  final List<Map<String, dynamic>>? details;

  bool get isSessionExpired {
    final type = errorType?.toLowerCase().trim();
    // Only interceptor-confirmed logout. Access-token expiry (`token_expired`)
    // is refreshable and must not wipe the session by itself.
    return type == 'session_expired';
  }

  factory ApiException.fromResponse(
    dynamic data, {
    int? statusCode,
    String fallback = 'Request failed',
    String? locale,
  }) {
    final payload = _unwrapNestPayload(data);
    if (payload is Map<String, dynamic>) {
      final errorAr = payload['errorAr']?.toString();
      final detail = payload['detail']?.toString();
      final errorCode =
          payload['code']?.toString() ?? payload['error']?.toString();
      final useAr = locale == 'ar' && errorAr != null && errorAr.isNotEmpty;

      var message = useAr
          ? errorAr
          : (payload['error'] ??
                    payload['message'] ??
                    payload['errorEn'] ??
                    fallback)
                .toString();

      if (errorCode == 'n8n_webhook_inactive' ||
          payload['error'] == 'n8n_webhook_inactive') {
        message = locale == 'ar'
            ? 'webhook n8n غير نشط — فعّل الـ workflow في n8n'
            : 'n8n webhook is not active — activate the workflow in n8n';
      } else if (detail != null &&
          detail.isNotEmpty &&
          (message == errorCode || message == payload['error'])) {
        message = detail.length > 180 ? '${detail.substring(0, 180)}…' : detail;
      }

      return ApiException(
        message: message,
        statusCode: statusCode,
        errorType: payload['errorType']?.toString() ?? errorCode,
        details: (payload['details'] as List?)
            ?.whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    }
    return ApiException(message: fallback, statusCode: statusCode);
  }

  static dynamic _unwrapNestPayload(dynamic data) {
    if (data is! Map<String, dynamic>) return data;
    final nested = data['message'];
    if (nested is Map<String, dynamic>) return nested;
    return data;
  }

  @override
  String toString() => message;
}

/// Thrown when the access token is no longer valid and refresh failed.
class SessionExpiredException implements Exception {
  const SessionExpiredException();

  String messageFor(String locale) {
    return locale == 'ar'
        ? 'انتهت الجلسة، برجاء تسجيل الدخول مرة أخرى'
        : 'Your session expired. Please sign in again.';
  }
}
