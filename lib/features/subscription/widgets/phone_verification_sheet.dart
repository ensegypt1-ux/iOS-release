import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../theme/app_theme.dart';
import '../providers/payment_providers.dart';
import '../widgets/subscription_ui_tokens.dart';

/// WhatsApp VerifyKit gate before Pro checkout (mirrors web RequirePhone modal).
Future<bool> showPhoneVerificationForPayment(
  BuildContext context,
  WidgetRef ref,
) async {
  final user = ref.read(authControllerProvider).user;
  if (user == null) return false;

  final needsProfile = (user.phoneNumber?.trim().isEmpty ?? true) ||
      (user.restaurantName?.trim().isEmpty ?? true);
  final needsVerification = !user.isPhoneVerified;

  if (!needsProfile && !needsVerification) return true;

  final verified = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => PhoneVerificationSheet(
      needsProfile: needsProfile,
      needsVerification: needsVerification,
    ),
  );

  return verified == true;
}

class PhoneVerificationSheet extends ConsumerStatefulWidget {
  const PhoneVerificationSheet({
    super.key,
    required this.needsProfile,
    required this.needsVerification,
  });

  final bool needsProfile;
  final bool needsVerification;

  @override
  ConsumerState<PhoneVerificationSheet> createState() =>
      _PhoneVerificationSheetState();
}

class _PhoneVerificationSheetState
    extends ConsumerState<PhoneVerificationSheet> {
  bool _starting = false;
  bool _checking = false;
  String? _reference;
  String? _deeplink;
  String? _error;
  Timer? _pollTimer;

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _startVerification() async {
    final locale = ref.read(localeProvider);
    setState(() {
      _starting = true;
      _error = null;
    });

    try {
      final result = await ref.read(verifykitRepositoryProvider).start(
            lang: locale,
          );
      if (!mounted) return;
      if (result.reference.isEmpty || result.deeplink.isEmpty) {
        setState(() {
          _starting = false;
          _error = AppStrings(locale).t('verificationStartError');
        });
        return;
      }
      setState(() {
        _starting = false;
        _reference = result.reference;
        _deeplink = result.deeplink;
      });
      _startPolling();
      await _openWhatsApp(result.deeplink);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _openWhatsApp(String deeplink) async {
    final uri = Uri.parse(deeplink);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkVerification();
    });
    _checkVerification();
  }

  Future<void> _checkVerification() async {
    final reference = _reference;
    if (reference == null || reference.isEmpty || _checking) return;

    setState(() => _checking = true);
    try {
      final result =
          await ref.read(verifykitRepositoryProvider).check(reference: reference);
      if (!mounted) return;

      if (result.verified) {
        _pollTimer?.cancel();
        await ref.read(authControllerProvider.notifier).refreshUser();
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
    } catch (_) {
      // Keep polling until timeout / user retries.
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.needsVerification && !widget.needsProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startVerification());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));
    final user = ref.watch(authControllerProvider).user;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: SubSpacing.md,
        right: SubSpacing.md,
        top: SubSpacing.md,
        bottom: MediaQuery.paddingOf(context).bottom + SubSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('phoneVerificationTitle'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: SubSpacing.sm),
          Text(
            s.t('phoneVerificationPaymentHint'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          if (widget.needsProfile) ...[
            const SizedBox(height: SubSpacing.md),
            Text(
              s.t('profileGateSubtitle'),
              style: theme.textTheme.bodyMedium,
            ),
          ],
          if (widget.needsVerification) ...[
            const SizedBox(height: SubSpacing.md),
            if (_starting || _checking)
              const Center(child: CircularProgressIndicator()),
            if (_deeplink != null) ...[
              FilledButton.icon(
                onPressed: () => _openWhatsApp(_deeplink!),
                icon: const Icon(Icons.chat_rounded),
                label: Text(s.t('openWhatsAppVerification')),
              ),
              const SizedBox(height: SubSpacing.sm),
              Text(
                s.t('phoneVerificationWaiting'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ] else if (!_starting) ...[
              FilledButton(
                onPressed: _startVerification,
                child: Text(s.t('startPhoneVerification')),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: SubSpacing.sm),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          if (user != null && user.isPhoneVerified && !widget.needsProfile) ...[
            const SizedBox(height: SubSpacing.md),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.t('continue')),
            ),
          ],
        ],
      ),
    );
  }
}
