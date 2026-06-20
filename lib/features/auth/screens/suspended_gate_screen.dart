import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/env.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/form_ui.dart';
import '../../../theme/app_theme.dart';
import '../providers/auth_providers.dart';
import '../utils/owner_logout.dart';

class SuspendedGateScreen extends ConsumerWidget {
  const SuspendedGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final user = ref.watch(authControllerProvider.select((a) => a.user));
    final note = user?.note?.trim();

    return GateScreenShell(
      title: s.t('suspendedTitle'),
      icon: Icons.block_rounded,
      subtitle: s.t('suspendedSubtitle'),
      note: note,
      actions: [
        AppPrimaryButton(
          label: s.t('whatsappSupport'),
          onPressed: () => launchUrl(Uri.parse(kWhatsAppSupportUrl)),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSecondaryButton(
          label: s.t('logout'),
          onPressed: () => performOwnerLogout(ref, context: context),
        ),
      ],
    );
  }
}
