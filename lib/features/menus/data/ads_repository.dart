import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/menu.dart';
import 'menu_activity_local_store.dart';

class MenuAd {
  const MenuAd({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.content,
    required this.contentAr,
    required this.imageUrl,
    this.linkUrl,
    this.position = 'banner',
    this.isActive = true,
  });

  final int id;
  final String title;
  final String titleAr;
  final String content;
  final String contentAr;
  final String imageUrl;
  final String? linkUrl;
  final String position;
  final bool isActive;

  factory MenuAd.fromJson(Map<String, dynamic> json) {
    return MenuAd(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString() ?? '',
      titleAr: json['titleAr']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      contentAr: json['contentAr']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? json['image']?.toString() ?? '',
      linkUrl: json['linkUrl']?.toString(),
      position: json['position']?.toString() ?? 'banner',
      isActive: json['isActive'] != false,
    );
  }

  String localizedTitle(String locale) {
    if (locale == 'ar') {
      return titleAr.trim().isNotEmpty ? titleAr.trim() : title.trim();
    }
    return title.trim().isNotEmpty ? title.trim() : titleAr.trim();
  }
}

class AdsRepository {
  AdsRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<({List<MenuAd> ads, PaginationMeta pagination})> fetchAds({
    required int menuId,
    int page = 1,
    int limit = 12,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/ads',
        queryParameters: {'page': page, 'limit': limit},
      );
      final data = response.data?['data'] as Map? ?? response.data;
      final ads = ((data?['ads'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => MenuAd.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final pagination = PaginationMeta.fromJson(
        Map<String, dynamic>.from(data?['pagination'] as Map? ?? {}),
      );
      return (ads: ads, pagination: pagination);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load advertisements');
    }
  }

  Future<int> createAd(int menuId, Map<String, dynamic> body) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        '/owner/menus/$menuId/ads',
        data: body,
      );
      final adId = (response.data?['data']?['adId'] as num?)?.toInt() ?? 0;
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.created,
        entityType: MenuActivityEntityType.ad,
        entityId: adId > 0 ? '$adId' : null,
        entityName: body['titleAr']?.toString() ?? body['title']?.toString(),
      );
      return adId;
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to create advertisement');
    }
  }

  Future<void> updateAd(
    int menuId,
    int adId,
    Map<String, dynamic> body,
  ) async {
    try {
      await _client.put<Map<String, dynamic>>('/owner/ads/$adId', data: body);
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.ad,
        entityId: '$adId',
        entityName: body['title']?.toString() ?? body['titleAr']?.toString(),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update advertisement');
    }
  }

  Future<void> deleteAd(
    int menuId,
    int adId, {
    String? entityName,
  }) async {
    try {
      await _client.delete<Map<String, dynamic>>('/owner/ads/$adId');
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.deleted,
        entityType: MenuActivityEntityType.ad,
        entityId: '$adId',
        entityName: entityName,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete advertisement');
    }
  }

}
