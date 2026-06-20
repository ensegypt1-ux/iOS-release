import 'package:dio/dio.dart';

import 'api_exception.dart';

bool responseBodyIndicatesTokenExpired(dynamic data) {
  final text = _bodyAsSearchableString(data);
  return text.contains('token expired') || text.contains('jwt expired');
}

bool isSessionExpiredDio(DioException error) {
  if (error.error is SessionExpiredException) return true;

  final status = error.response?.statusCode;
  if (status == 401) return true;

  return responseBodyIndicatesTokenExpired(error.response?.data);
}

bool isSessionExpiredError(Object error) {
  if (error is SessionExpiredException) return true;
  if (error is ApiException) return error.isSessionExpired;
  if (error is DioException) return isSessionExpiredDio(error);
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

String _bodyAsSearchableString(dynamic data) {
  if (data == null) return '';
  if (data is String) return data.toLowerCase();
  if (data is Map) {
    return data.values.map((value) => value?.toString() ?? '').join(' ').toLowerCase();
  }
  return data.toString().toLowerCase();
}
