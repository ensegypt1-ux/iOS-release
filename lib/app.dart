import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/firebase/firebase_messaging_providers.dart';
import 'core/routing/app_router.dart';
import 'core/routing/navigator_keys.dart';
import 'core/l10n/app_strings.dart';
import 'features/auth/widgets/logout_loading_overlay.dart';
import 'core/network/owner_api_client.dart';
import 'features/auth/providers/auth_providers.dart';
import 'theme/app_theme.dart';

class EnsOwnerApp extends ConsumerWidget {
  const EnsOwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(firebaseMessagingServiceProvider);

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      final wasAuthenticated = previous?.status == AuthStatus.authenticated;
      final isLoggedOut = next.status == AuthStatus.unauthenticated;
      if (!wasAuthenticated || !isLoggedOut || !next.sessionExpired) return;

      final locale = ref.read(localeProvider);
      final messengerContext = rootNavigatorKey.currentContext;
      if (messengerContext == null) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!messengerContext.mounted) return;
        ScaffoldMessenger.of(messengerContext).showSnackBar(
          SnackBar(content: Text(AppStrings(locale).t('sessionExpired'))),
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
        return LogoutLoadingOverlay(
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
