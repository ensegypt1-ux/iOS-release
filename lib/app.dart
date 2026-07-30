import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/firebase/firebase_messaging_providers.dart';
import 'core/realtime/owner_realtime_providers.dart';
import 'core/routing/app_router.dart';
import 'core/routing/navigator_keys.dart';
import 'core/l10n/app_strings.dart';
import 'core/updates/app_update_checker.dart';
import 'features/auth/widgets/logout_loading_overlay.dart';
import 'core/network/owner_api_client.dart';
import 'features/auth/providers/auth_providers.dart';
import 'shared/widgets/ensmenu_notification.dart';
import 'theme/app_theme.dart';

class EnsOwnerApp extends ConsumerWidget {
  const EnsOwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(firebaseMessagingServiceProvider);
    // Keeps the socket bound to the current session and routes push refreshes.
    ref.watch(ownerRealtimeControllerProvider);
    // Subscribes every owned menu, so orders arrive live even with no screen open.
    ref.watch(ownerRealtimeAllMenusProvider);

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      final leftBootstrap =
          previous?.status == AuthStatus.unknown &&
          next.status != AuthStatus.unknown;
      if (leftBootstrap) {
        scheduleAppUpdateCheck(ref);
      }

      final wasAuthenticated = previous?.status == AuthStatus.authenticated;
      final isLoggedOut = next.status == AuthStatus.unauthenticated;
      if (!wasAuthenticated || !isLoggedOut || !next.sessionExpired) return;

      final locale = ref.read(localeProvider);
      final messengerContext = rootNavigatorKey.currentContext;
      if (messengerContext == null) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!messengerContext.mounted) return;
        EnsmenuNotification.warning(
          messengerContext,
          AppStrings(locale).t('sessionExpired'),
        );
        ref.read(authControllerProvider.notifier).clearSessionExpiredFlag();
      });
    });

    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: AppStrings(locale).t('appTitle'),
      debugShowCheckedModeBanner: false,
      locale: Locale(locale),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildAppTheme(),
      routerConfig: router,
      builder: (context, child) {
        return OwnerRealtimeLifecycleObserver(
          child: LogoutLoadingOverlay(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
