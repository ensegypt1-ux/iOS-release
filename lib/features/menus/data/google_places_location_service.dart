import 'package:dio/dio.dart';

import '../../../core/network/api_error_utils.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';

/// Google Places Autocomplete prediction (web-parity location search).
class GooglePlacePrediction {
  const GooglePlacePrediction({
    required this.placeId,
    required this.description,
    this.mainText,
    this.secondaryText,
  });

  final String placeId;
  final String description;
  final String? mainText;
  final String? secondaryText;
}

/// Lat/lng resolved from Place Details or Geocoding.
class GoogleLatLng {
  const GoogleLatLng({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Typed maps failure for the branch location picker (not empty-results).
class MapsLocationException implements Exception {
  const MapsLocationException({
    required this.code,
    required this.messageKey,
    this.statusCode,
    this.blocksFurtherSearch = false,
  });

  /// Gateway / local error code.
  final String code;

  /// [AppStrings] key for localized UI.
  final String messageKey;

  final int? statusCode;

  /// When true, picker should stop autocomplete/geocode retries until session recovers.
  final bool blocksFurtherSearch;

  @override
  String toString() => 'MapsLocationException($code)';
}

/// Places Autocomplete + Details + Geocode via authenticated Mobile Gateway.
///
/// Never calls Google Maps HTTP APIs directly and never sends a Google API key.
class GooglePlacesLocationService {
  GooglePlacesLocationService(this._client);

  final OwnerApiClient _client;

  Future<List<GooglePlacePrediction>> autocomplete(
    String input, {
    String language = 'en',
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return const [];

    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/maps/places/autocomplete',
        queryParameters: {
          'input': trimmed,
          'language': language == 'ar' ? 'ar' : 'en',
        },
      );
      final predictions = response.data?['predictions'];
      if (predictions is! List) return const [];
      return predictions.whereType<Map>().map((raw) {
        final map = Map<String, dynamic>.from(raw);
        return GooglePlacePrediction(
          placeId: map['placeId']?.toString() ?? '',
          description: map['description']?.toString() ?? '',
          mainText: map['mainText']?.toString(),
          secondaryText: map['secondaryText']?.toString(),
        );
      }).where((p) => p.placeId.isNotEmpty).toList();
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<GoogleLatLng?> placeDetails(
    String placeId, {
    String language = 'en',
  }) async {
    if (placeId.trim().isEmpty) return null;
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/maps/places/details',
        queryParameters: {
          'placeId': placeId.trim(),
          'language': language == 'ar' ? 'ar' : 'en',
        },
      );
      return _latLngFrom(response.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<GoogleLatLng?> geocodeAddress(
    String address, {
    String language = 'en',
  }) async {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return null;
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/maps/geocode',
        queryParameters: {
          'address': trimmed,
          'language': language == 'ar' ? 'ar' : 'en',
        },
      );
      return _latLngFrom(response.data);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  GoogleLatLng? _latLngFrom(Map<String, dynamic>? data) {
    if (data == null) return null;
    final lat = (data['latitude'] as num?)?.toDouble();
    final lng = (data['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    if (!lat.isFinite || !lng.isFinite) return null;
    return GoogleLatLng(latitude: lat, longitude: lng);
  }

  MapsLocationException _mapDioError(DioException e) {
    // Session expiry after interceptor refresh attempts.
    if (e.error is SessionExpiredException || isAccessTokenExpiredDio(e)) {
      return const MapsLocationException(
        code: 'TOKEN_EXPIRED',
        messageKey: 'branchMapsAuthFailed',
        statusCode: 401,
        blocksFurtherSearch: true,
      );
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;
    final payload = data is Map ? Map<String, dynamic>.from(data) : null;
    final nested = payload?['message'];
    final body = nested is Map
        ? Map<String, dynamic>.from(nested)
        : payload;
    final code = (body?['code'] ?? body?['errorType'] ?? '')
        .toString()
        .trim()
        .toUpperCase();

    if (status == 401 ||
        code == 'AUTH_REQUIRED' ||
        code == 'TOKEN_EXPIRED' ||
        code == 'AUTH_INVALID_TOKEN') {
      return MapsLocationException(
        code: code.isEmpty ? 'AUTH_REQUIRED' : code,
        messageKey: 'branchMapsAuthFailed',
        statusCode: status,
        blocksFurtherSearch: true,
      );
    }

    if (status == 403 || code == 'OWNER_AUTH_REQUIRED') {
      return const MapsLocationException(
        code: 'OWNER_AUTH_REQUIRED',
        messageKey: 'branchMapsAuthFailed',
        statusCode: 403,
        blocksFurtherSearch: true,
      );
    }

    if (status == 429 || code == 'MAPS_RATE_LIMITED' || code == 'MAPS_QUOTA_EXCEEDED') {
      return MapsLocationException(
        code: code.isEmpty ? 'MAPS_RATE_LIMITED' : code,
        messageKey: 'branchMapsRateLimited',
        statusCode: status ?? 429,
      );
    }

    if (code == 'MAPS_NOT_CONFIGURED' ||
        (status == 503 && code.contains('NOT_CONFIGURED'))) {
      return const MapsLocationException(
        code: 'MAPS_NOT_CONFIGURED',
        messageKey: 'branchMapsNotConfigured',
        statusCode: 503,
      );
    }

    if (code == 'MAPS_UPSTREAM_TIMEOUT' ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionTimeout) {
      return const MapsLocationException(
        code: 'MAPS_UPSTREAM_TIMEOUT',
        messageKey: 'branchMapsTimeout',
        statusCode: 503,
      );
    }

    if (status == 503 ||
        code.startsWith('MAPS_') ||
        code == 'PEXELS_SEARCH_FAILED') {
      return MapsLocationException(
        code: code.isEmpty ? 'MAPS_UPSTREAM_ERROR' : code,
        messageKey: 'branchMapsServiceError',
        statusCode: status,
      );
    }

    if (e.response == null) {
      return const MapsLocationException(
        code: 'NETWORK',
        messageKey: 'branchMapsServiceError',
      );
    }

    return MapsLocationException(
      code: code.isEmpty ? 'MAPS_ERROR' : code,
      messageKey: 'branchMapsServiceError',
      statusCode: status,
    );
  }
}
