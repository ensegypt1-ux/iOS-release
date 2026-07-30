import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';

/// Owner push token registration.
///
/// Tokens are stored by Express on `Users.fcmToken` — the only store the
/// backend notification sender reads. The gateway-local device registry
/// (`/owner/notifications/devices/*`) is deprecated and no longer called.
class PushNotificationsRepository {
  PushNotificationsRepository(this._client);

  final OwnerApiClient _client;

  static final _sessionSafeOptions = Options(
    extra: const {'skipSessionRecovery': true},
  );

  Future<void> registerFcmToken({required String fcmToken}) async {
    await _client.post<Map<String, dynamic>>(
      '/owner/user/fcm-token',
      data: {'fcmToken': fcmToken},
      options: _sessionSafeOptions,
    );
  }

  /// Diagnostics only — `{ hasFcmToken: bool }`.
  Future<bool> hasRegisteredToken() async {
    final response = await _client.get<Map<String, dynamic>>(
      '/owner/user/fcm-token/status',
      options: _sessionSafeOptions,
    );
    return response.data?['hasFcmToken'] == true;
  }
}
