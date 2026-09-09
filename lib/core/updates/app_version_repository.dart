import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/owner_api_client.dart';
import 'app_version_info.dart';

class AppVersionRepository {
  AppVersionRepository(this._client);

  final OwnerApiClient _client;

  static const _path = '/api/public/app-version/latest';
  static const _timeout = Duration(seconds: 8);

  Future<AppVersionInfo> fetch() async {
    final response = await _client.get<Map<String, dynamic>>(
      _path,
      skipAuth: true,
      options: Options(
        connectTimeout: _timeout,
        receiveTimeout: _timeout,
        sendTimeout: _timeout,
        extra: const {'skipSessionRecovery': true},
      ),
    );

    final data = response.data;
    if (data == null) {
      throw StateError('Empty app version response');
    }
    return AppVersionInfo.fromJson(data);
  }
}

final appVersionRepositoryProvider = Provider<AppVersionRepository>((ref) {
  return AppVersionRepository(ref.watch(apiClientProvider));
});
