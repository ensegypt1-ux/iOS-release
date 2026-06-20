import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import 'menu_activity_local_store.dart';

class MenuCustomization {
  const MenuCustomization({
    required this.menuId,
    this.primaryColor = '#7C3AED',
    this.secondaryColor = '#6366F1',
    this.backgroundColor = '#ffffff',
    this.textColor = '#0f172a',
    this.heroTitleAr = '',
    this.heroSubtitleAr = '',
    this.heroTitleEn = '',
    this.heroSubtitleEn = '',
  });

  final int menuId;
  final String primaryColor;
  final String secondaryColor;
  final String backgroundColor;
  final String textColor;
  final String heroTitleAr;
  final String heroSubtitleAr;
  final String heroTitleEn;
  final String heroSubtitleEn;

  factory MenuCustomization.fromJson(Map<String, dynamic> json) {
    return MenuCustomization(
      menuId: (json['menuId'] as num?)?.toInt() ?? 0,
      primaryColor: json['primaryColor']?.toString() ?? '#7C3AED',
      secondaryColor: json['secondaryColor']?.toString() ?? '#6366F1',
      backgroundColor: json['backgroundColor']?.toString() ?? '#ffffff',
      textColor: json['textColor']?.toString() ?? '#0f172a',
      heroTitleAr: json['heroTitleAr']?.toString() ?? '',
      heroSubtitleAr: json['heroSubtitleAr']?.toString() ?? '',
      heroTitleEn: json['heroTitleEn']?.toString() ?? '',
      heroSubtitleEn: json['heroSubtitleEn']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'primaryColor': primaryColor,
        'secondaryColor': secondaryColor,
        'backgroundColor': backgroundColor,
        'textColor': textColor,
        'heroTitleAr': heroTitleAr,
        'heroSubtitleAr': heroSubtitleAr,
        'heroTitleEn': heroTitleEn,
        'heroSubtitleEn': heroSubtitleEn,
      };
}

class MenuCustomizationRepository {
  MenuCustomizationRepository(this._client, this._recorder);

  final OwnerApiClient _client;
  final MenuActivityRecorder _recorder;

  Future<MenuCustomization> fetch(int menuId) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/customizations',
      );
      return MenuCustomization.fromJson(response.data ?? {'menuId': menuId});
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load design settings');
    }
  }

  Future<void> update(int menuId, Map<String, dynamic> body) async {
    try {
      await _client.put<Map<String, dynamic>>(
        '/owner/menus/$menuId/customizations',
        data: body,
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.theme,
        entityId: '$menuId',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to save design settings');
    }
  }

  Future<void> reset(int menuId) async {
    try {
      await _client.delete<Map<String, dynamic>>(
        '/owner/menus/$menuId/customizations',
      );
      await _recorder.record(
        menuId: menuId,
        actionKind: MenuActivityActionKind.updated,
        entityType: MenuActivityEntityType.theme,
        entityId: '$menuId',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to reset design settings');
    }
  }
}
