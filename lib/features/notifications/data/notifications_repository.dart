import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../models/owner_notification.dart';

/// Upstream caps the list at 50 and offers no offset paging, so the inbox asks
/// for the maximum and tells the user the list is capped.
const kOwnerNotificationsLimit = 50;

class NotificationsRepository {
  NotificationsRepository(this._client);

  final OwnerApiClient _client;

  static const _basePath = '/owner/user/notifications';

  Future<OwnerNotificationInbox> fetchInbox({
    int limit = kOwnerNotificationsLimit,
  }) async {
    try {
      final response = await _client.get<dynamic>(
        _basePath,
        queryParameters: {'limit': limit},
      );
      final data = response.data;
      if (data is! Map) return const OwnerNotificationInbox();
      final raw = (data['notifications'] as List?) ?? const [];
      return OwnerNotificationInbox(
        notifications: raw
            .whereType<Map>()
            .map((e) => OwnerNotification.fromJson(Map<String, dynamic>.from(e)))
            .whereType<OwnerNotification>()
            .toList(),
        unreadCount: int.tryParse(data['unreadCount']?.toString() ?? '') ?? 0,
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load notifications');
    }
  }

  Future<void> markRead(int id) async {
    try {
      await _client.patch<dynamic>('$_basePath/$id/read');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update notification');
    }
  }

  Future<void> markAllRead() async {
    try {
      await _client.patch<dynamic>('$_basePath/read-all');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to update notifications');
    }
  }

  Future<void> remove(int id) async {
    try {
      await _client.delete<dynamic>('$_basePath/$id');
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to delete notification');
    }
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(apiClientProvider));
});
