import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';

/// Mirrors backend `DeliveryMode` (`governorates` | `distance`).
enum DeliveryMode { governorates, distance }

DeliveryMode deliveryModeFromString(String? raw) {
  return raw?.trim().toLowerCase() == 'distance'
      ? DeliveryMode.distance
      : DeliveryMode.governorates;
}

String deliveryModeToString(DeliveryMode mode) {
  return mode == DeliveryMode.distance ? 'distance' : 'governorates';
}

class DeliverySettings {
  const DeliverySettings({
    required this.deliveryOn,
    required this.deliveryWhatsAppOn,
    this.deliveryMode = DeliveryMode.governorates,
    this.deliveryPhone,
    this.phoneNumber,
  });

  final bool deliveryOn;
  final bool deliveryWhatsAppOn;
  final DeliveryMode deliveryMode;
  final String? deliveryPhone;
  final String? phoneNumber;

  factory DeliverySettings.fromJson(Map<String, dynamic> json) {
    return DeliverySettings(
      deliveryOn: json['deliveryOn'] == true,
      deliveryWhatsAppOn: json['deliveryWhatsAppOn'] != false,
      deliveryMode: deliveryModeFromString(json['deliveryMode']?.toString()),
      deliveryPhone: json['deliveryPhone']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
    );
  }

  String get resolvedPhone {
    final delivery = deliveryPhone?.trim() ?? '';
    if (delivery.isNotEmpty) return delivery;
    return phoneNumber?.trim() ?? '';
  }
}

class DeliveryGovernorate {
  const DeliveryGovernorate({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.lat,
    required this.lan,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final double price;
  final double lat;
  final double lan;

  factory DeliveryGovernorate.fromJson(Map<String, dynamic> json) {
    return DeliveryGovernorate(
      id: int.parse(json['id'].toString()),
      nameAr: json['nameAr']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? '',
      price: double.tryParse(json['price']?.toString() ?? '') ?? 0,
      lat: double.tryParse(json['lat']?.toString() ?? '') ?? 0,
      lan: double.tryParse(json['lan']?.toString() ?? '') ?? 0,
    );
  }
}

/// Mirrors backend `Branches` + `BranchTranslations` (distance-based delivery).
class MenuBranch {
  const MenuBranch({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.addressAr,
    this.addressEn,
    this.phone,
    this.latitude,
    this.longitude,
    this.deliveryBasePrice,
    this.deliveryPricePerKm,
    this.maxDeliveryRadiusKm,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String? addressAr;
  final String? addressEn;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final double? deliveryBasePrice;
  final double? deliveryPricePerKm;
  final double? maxDeliveryRadiusKm;

  bool get isDeliveryConfigured =>
      latitude != null &&
      longitude != null &&
      deliveryBasePrice != null &&
      deliveryPricePerKm != null &&
      maxDeliveryRadiusKm != null;

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  factory MenuBranch.fromJson(Map<String, dynamic> json) {
    return MenuBranch(
      id: parseIntSafe(json['id']),
      nameAr: json['nameAr']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? '',
      addressAr: json['addressAr']?.toString(),
      addressEn: json['addressEn']?.toString(),
      phone: json['phone']?.toString(),
      latitude: parseDoubleSafe(json['latitude']),
      longitude: parseDoubleSafe(json['longitude']),
      deliveryBasePrice: parseDoubleSafe(json['deliveryBasePrice']),
      deliveryPricePerKm: parseDoubleSafe(json['deliveryPricePerKm']),
      maxDeliveryRadiusKm: parseDoubleSafe(json['maxDeliveryRadiusKm']),
    );
  }
}

class NominatimSearchResult {
  const NominatimSearchResult({
    required this.placeId,
    required this.displayName,
    required this.lat,
    required this.lon,
    this.nameAr,
    this.nameEn,
  });

  final int placeId;
  final String displayName;
  final String lat;
  final String lon;
  final String? nameAr;
  final String? nameEn;

  factory NominatimSearchResult.fromJson(Map<String, dynamic> json) {
    final namedetails = json['namedetails'];
    final displayName = json['display_name']?.toString() ?? '';
    final fallback = displayName.split(',').first.trim();
    String? nameAr;
    String? nameEn;
    if (namedetails is Map) {
      nameAr =
          namedetails['name:ar']?.toString() ?? namedetails['name']?.toString();
      nameEn =
          namedetails['name:en']?.toString() ?? namedetails['name']?.toString();
    }
    return NominatimSearchResult(
      placeId: int.tryParse(json['place_id']?.toString() ?? '') ?? 0,
      displayName: displayName,
      lat: json['lat']?.toString() ?? '',
      lon: json['lon']?.toString() ?? '',
      nameAr: nameAr ?? fallback,
      nameEn: nameEn ?? fallback,
    );
  }
}

/// Menu-scoped delivery settings, zones and branches (per-menu delivery).
class DeliverySettingsRepository {
  DeliverySettingsRepository(this._client);

  final OwnerApiClient _client;
  static final Dio _nominatimDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept-Language': 'ar,en',
        'User-Agent': 'ENSmenu-delivery-settings/1.0',
      },
    ),
  );

  Future<DeliverySettings> fetchSettings(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/settings',
      );
      return DeliverySettings.fromJson(response.data ?? {});
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load delivery settings');
    }
  }

  Future<void> updateSettings(
    int menuId, {
    required bool deliveryOn,
    required bool deliveryWhatsAppOn,
    String? deliveryPhone,
    DeliveryMode? deliveryMode,
  }) async {
    try {
      final body = <String, dynamic>{
        'deliveryOn': deliveryOn,
        'deliveryWhatsAppOn': deliveryWhatsAppOn,
      };
      if (deliveryWhatsAppOn && (deliveryPhone?.trim().isNotEmpty ?? false)) {
        body['deliveryPhone'] = deliveryPhone!.trim();
      }
      if (deliveryMode != null) {
        body['deliveryMode'] = deliveryModeToString(deliveryMode);
      }
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/settings',
        data: body,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to save delivery settings');
    }
  }

  Future<List<DeliveryGovernorate>> fetchGovernorates(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/governorates',
      );
      final data = response.data;
      final raw = data?['governorates'] ?? data;
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map(
            (e) => DeliveryGovernorate.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load delivery zones');
    }
  }

  /// Same payload shape as web `handleSaveGov`.
  static Map<String, dynamic> buildGovernoratePayload({
    required String nameAr,
    required String nameEn,
    required String priceText,
    required String latText,
    required String lanText,
  }) {
    return {
      'nameAr': nameAr,
      'nameEn': nameEn,
      'price': double.tryParse(priceText.trim()) ?? 0,
      'lat': double.tryParse(latText.trim()) ?? 0,
      'lan': double.tryParse(lanText.trim()) ?? 0,
    };
  }

  Future<void> createGovernorate(
    int menuId, {
    required Map<String, dynamic> payload,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/governorates',
        data: payload,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to add delivery zone');
    }
  }

  Future<void> updateGovernorate(
    int menuId,
    int id, {
    required Map<String, dynamic> payload,
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/governorates/$id',
        data: payload,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update delivery zone');
    }
  }

  Future<void> deleteGovernorate(int menuId, int id) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/delivery/governorates/$id',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete delivery zone');
    }
  }

  Future<List<MenuBranch>> fetchBranches(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/branches',
      );
      final raw = response.data?['branches'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => MenuBranch.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load branches');
    }
  }

  static Map<String, dynamic> buildBranchPayload({
    required String nameAr,
    required String nameEn,
    String? addressAr,
    String? addressEn,
    String? phone,
    required String latText,
    required String lonText,
    required String basePriceText,
    required String pricePerKmText,
    required String maxRadiusKmText,
  }) {
    // Match web dashboard: only send fields the web branch flow uses.
    // Never send null/empty optional strings (express-validator rejects null).
    final body = <String, dynamic>{
      'nameAr': nameAr.trim(),
      'nameEn': nameEn.trim(),
      'latitude': double.tryParse(latText.trim()) ?? 0,
      'longitude': double.tryParse(lonText.trim()) ?? 0,
      'deliveryBasePrice': double.tryParse(basePriceText.trim()) ?? 0,
      'deliveryPricePerKm': double.tryParse(pricePerKmText.trim()) ?? 0,
      'maxDeliveryRadiusKm': double.tryParse(maxRadiusKmText.trim()) ?? 0,
    };

    final trimmedAddressAr = addressAr?.trim();
    if (trimmedAddressAr != null && trimmedAddressAr.isNotEmpty) {
      body['addressAr'] = trimmedAddressAr;
    }
    final trimmedAddressEn = addressEn?.trim();
    if (trimmedAddressEn != null && trimmedAddressEn.isNotEmpty) {
      body['addressEn'] = trimmedAddressEn;
    }
    final trimmedPhone = phone?.trim();
    if (trimmedPhone != null && trimmedPhone.isNotEmpty) {
      body['phone'] = trimmedPhone;
    }
    return body;
  }

  Future<void> createBranch(
    int menuId, {
    required Map<String, dynamic> payload,
  }) async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/branches',
        data: payload,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to add branch');
    }
  }

  Future<void> updateBranch(
    int menuId,
    int branchId, {
    required Map<String, dynamic> payload,
  }) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/branches/$branchId',
        data: payload,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update branch');
    }
  }

  Future<void> deleteBranch(int menuId, int branchId) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/branches/$branchId',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete branch');
    }
  }

  Future<List<NominatimSearchResult>> searchLocations(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    try {
      final response = await _nominatimDio.get<List<dynamic>>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': trimmed,
          'format': 'json',
          'limit': 6,
          'namedetails': 1,
        },
      );
      final list = response.data ?? const [];
      return list
          .whereType<Map>()
          .map(
            (e) => NominatimSearchResult.fromJson(Map<String, dynamic>.from(e)),
          )
          .where((r) => r.placeId > 0)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
