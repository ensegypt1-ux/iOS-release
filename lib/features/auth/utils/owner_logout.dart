import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/routing/navigator_keys.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../providers/auth_providers.dart';

/// Centralized owner logout entry point for all UI surfaces.
Future<void> performOwnerLogout(
  WidgetRef ref, {
  BuildContext? context,
  bool sessionExpired = false,
}) async {
  await ref.read(authControllerProvider.notifier).logout(
        sessionExpired: sessionExpired,
      );

  final error = ref.read(authControllerProvider).error;
  if (error == null || error.isEmpty) return;

  final locale = ref.read(localeProvider);
  final message = AppStrings(locale).t('logoutFailed');
  final messengerContext = (context != null && context.mounted)
      ? context
      : rootNavigatorKey.currentContext;
  if (messengerContext == null || !messengerContext.mounted) return;

  EnsmenuNotification.error(messengerContext, message);
}
