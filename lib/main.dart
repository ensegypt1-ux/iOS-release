import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/network/owner_api_client.dart';
import 'core/storage/locale_storage.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/providers/auth_providers.dart';
import 'features/menus/data/menu_activity_local_store.dart';
import 'features/menus/data/menu_activity_recorder_provider.dart';
import 'features/profile/data/contact_page_repository.dart';

/// Must run before any [WebViewController] / [WebViewWidget] (payment checkout).
void _ensureWebViewPlatform() {
  if (WebViewPlatform.instance != null) return;
  if (defaultTargetPlatform == TargetPlatform.android) {
    WebViewPlatform.instance = AndroidWebViewPlatform();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  _ensureWebViewPlatform();
  await ContactPageRepository.preloadAll();

  final tokenStorage = TokenStorage();
  final localeStorage = LocaleStorage();
  final menuActivityStore = await MenuActivityLocalStore.create();

  runApp(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStorage),
        localeStorageProvider.overrideWithValue(localeStorage),
        menuActivityLocalStoreProvider.overrideWithValue(menuActivityStore),
        apiClientProvider.overrideWith((ref) {
          return OwnerApiClient(
            tokenStorage: tokenStorage,
            localeStorage: localeStorage,
            onTokensUpdated: (access, refresh) async {
              ref
                  .read(authControllerProvider.notifier)
                  .updateTokens(access, refresh);
            },
            onLogout: ({bool sessionExpired = false}) async {
              await ref
                  .read(authControllerProvider.notifier)
                  .logout(sessionExpired: sessionExpired);
            },
          );
        }),
      ],
      child: const EnsOwnerApp(),
    ),
  );
}
