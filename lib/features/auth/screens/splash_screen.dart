import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../providers/auth_providers.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';

class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final auth = ref.watch(authControllerProvider);

    return Directionality(
      textDirection: locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: EnsmenuLoadingScreen(
        message: auth.isLoading || auth.status == AuthStatus.unknown
            ? s.t('loading')
            : null,
        errorMessage: auth.error,
        retryLabel: s.t('retry'),
        onRetry: auth.error != null
            ? () => ref.read(authControllerProvider.notifier).bootstrap(force: true)
            : null,
      ),
    );
  }
}
