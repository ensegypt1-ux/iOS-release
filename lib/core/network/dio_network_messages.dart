import 'package:dio/dio.dart';

/// User-facing messages for transport-layer failures (no HTTP response).
class DioNetworkMessages {
  static String userMessage(DioException error, {String fallback = 'Request failed'}) {
    if (error.response != null) {
      return fallback;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timed out — server did not respond in time';
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Request timed out — try again';
      case DioExceptionType.badCertificate:
        return 'Secure connection failed — SSL certificate rejected';
      case DioExceptionType.connectionError:
        final inner = error.error?.toString().toLowerCase() ?? '';
        if (inner.contains('failed host lookup') ||
            inner.contains('no address associated with hostname')) {
          return 'Cannot resolve server address — check DNS/network';
        }
        if (inner.contains('connection refused')) {
          return 'Connection refused — gateway may be down';
        }
        if (inner.contains('handshake') || inner.contains('certificate')) {
          return 'Secure connection failed — SSL/TLS error';
        }
        return 'Network error — cannot reach server';
      case DioExceptionType.cancel:
        return 'Request was cancelled';
      default:
        return error.message?.isNotEmpty == true ? error.message! : fallback;
    }
  }
}
