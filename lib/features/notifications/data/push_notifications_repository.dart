import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';

class PushNotificationsRepository {
  PushNotificationsRepository(this._client);

  final OwnerApiClient _client;

  static final _sessionSafeOptions = Options(
    extra: const {'skipSessionRecovery': true},
  );

  Future<void> registerDevice({
    required String deviceId,
    required String platform,
    required String fcmToken,
  }) async {
    await _client.post<Map<String, dynamic>>(
      '/owner/notifications/devices/register',
      data: {
        'deviceId': deviceId,
        'platform': platform,
        'fcmToken': fcmToken,
      },
      options: _sessionSafeOptions,
    );
  }

  Future<void> unregisterDevice({
    required String deviceId,
  }) async {
    await _client.post<Map<String, dynamic>>(
      '/owner/notifications/devices/unregister',
      data: {'deviceId': deviceId},
      options: _sessionSafeOptions,
    );
  }
}
