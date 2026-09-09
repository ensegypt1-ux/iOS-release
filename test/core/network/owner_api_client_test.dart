import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ens_owner_app/core/network/api_error_utils.dart';
import 'package:ens_owner_app/core/network/owner_api_client.dart';
import 'package:ens_owner_app/core/storage/locale_storage.dart';
import 'package:ens_owner_app/core/storage/token_storage.dart';

class MemoryTokenStorage extends Fake implements TokenStorage {
  String? accessToken = 'initial-access-token';
  String? refreshToken = 'initial-refresh-token';

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }
}

class MemoryLocaleStorage extends Fake implements LocaleStorage {
  @override
  Future<String> readLocale() async => 'en';
}

class MockAdapter implements HttpClientAdapter {
  MockAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('OwnerApiClient Direct Backend', () {
    late MemoryTokenStorage tokenStorage;
    late MemoryLocaleStorage localeStorage;

    setUp(() {
      tokenStorage = MemoryTokenStorage();
      localeStorage = MemoryLocaleStorage();
    });

    test('normalizes /owner/* path to /api/* in onRequest', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://ensapi.ensbot.net'));
      String? executedPath;

      dio.httpClientAdapter = MockAdapter((options) async {
        executedPath = options.path;
        return ResponseBody.fromString(
          jsonEncode({'ok': true}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final client = OwnerApiClient(
        tokenStorage: tokenStorage,
        localeStorage: localeStorage,
        onTokensUpdated: (_, __) async {},
        onLogout: ({bool sessionExpired = false}) async {},
        dio: dio,
      );

      await client.get<Map<String, dynamic>>('/owner/dashboard/menus');
      expect(executedPath, '/api/dashboard/menus');
    });

    test('isAccessTokenExpiredDio recognizes access_token_expired and bilingual text', () {
      final req = RequestOptions(path: '/api/test');
      final errCode = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'code': 'access_token_expired'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(isAccessTokenExpiredDio(errCode), isTrue);

      final errText = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'message': 'access token expired'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(isAccessTokenExpiredDio(errText), isTrue);

      final errAr = DioException(
        requestOptions: req,
        response: Response(
          requestOptions: req,
          statusCode: 401,
          data: {'message': 'انتهت صلاحية الرمز'},
        ),
        type: DioExceptionType.badResponse,
      );
      expect(isAccessTokenExpiredDio(errAr), isTrue);
    });

    test('shared refresh calls /api/auth/refresh and retries request', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://ensapi.ensbot.net'));
      var attempts = 0;
      var refreshCalled = false;

      dio.httpClientAdapter = MockAdapter((options) async {
        if (options.path == '/api/auth/refresh') {
          refreshCalled = true;
          return ResponseBody.fromString(
            jsonEncode({
              'accessToken': 'new-access-token',
              'refreshToken': 'new-refresh-token',
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }

        if (options.path == '/api/menus') {
          attempts++;
          if (attempts == 1) {
            return ResponseBody.fromString(
              jsonEncode({'code': 'ACCESS_TOKEN_EXPIRED'}),
              401,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode({'menus': []}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
        }

        return ResponseBody.fromString('{}', 404);
      });

      final client = OwnerApiClient(
        tokenStorage: tokenStorage,
        localeStorage: localeStorage,
        onTokensUpdated: (_, __) async {},
        onLogout: ({bool sessionExpired = false}) async {},
        dio: dio,
      );

      final res = await client.get<Map<String, dynamic>>('/owner/menus');
      expect(res.data?['menus'], isEmpty);
      expect(refreshCalled, isTrue);
      expect(attempts, 2);
      expect(await tokenStorage.getAccessToken(), 'new-access-token');
      expect(await tokenStorage.getRefreshToken(), 'new-refresh-token');
    });
  });
}
