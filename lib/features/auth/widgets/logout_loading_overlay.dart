import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../providers/auth_providers.dart';
import '../../../shared/widgets/ensmenu_loading_screen.dart';

/// Blocks interaction and shows progress while logout is running.
class LogoutLoadingOverlay extends ConsumerWidget {
  const LogoutLoadingOverlay({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggingOut = ref.watch(
      authControllerProvider.select((auth) => auth.isLoggingOut),
    );
    final locale = ref.watch(localeProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        if (isLoggingOut)
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.25),
              child: EnsmenuLoadingScreen(
                compact: true,
                message: AppStrings(locale).t('loggingOut'),
              ),
            ),
          ),
      ],
    );
  }
}
