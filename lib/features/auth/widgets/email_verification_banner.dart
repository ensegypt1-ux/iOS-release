import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/menus_home_theme.dart';
import '../data/auth_repository.dart';
import '../providers/auth_providers.dart';

/// Nudge shown while the signed-in account still has an unverified email.
///
/// Verification itself happens on the web — the emailed link points there — so
/// this only resends and reports status. Dismissing hides it for the session.
class EmailVerificationBanner extends ConsumerStatefulWidget {
  const EmailVerificationBanner({super.key});

  @override
  ConsumerState<EmailVerificationBanner> createState() =>
      _EmailVerificationBannerState();
}

class _EmailVerificationBannerState
    extends ConsumerState<EmailVerificationBanner> {
  /// The gateway throttle is the only server-side limit (upstream defines a
  /// limiter but never mounts it), so the button holds itself back too.
  static const _cooldown = Duration(seconds: 60);

  bool _dismissed = false;
  bool _sending = false;
  DateTime? _lastSentAt;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  bool get _inCooldown {
    final last = _lastSentAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < _cooldown;
  }

  Future<void> _resend(String email, String locale, AppStrings s) async {
    if (_sending) return;
    if (_inCooldown) {
      EnsmenuNotification.warning(context, s.t('emailVerifyCooldown'));
      return;
    }

    setState(() => _sending = true);
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .resendVerification(email: email, locale: locale);
      if (!mounted) return;

      switch (result) {
        case ResendVerificationResult.sent:
          _startCooldown();
          EnsmenuNotification.success(context, s.t('emailVerifyResent'));
        case ResendVerificationResult.alreadyVerified:
          // The local session is stale, not wrong input — reload it and the
          // banner disappears on its own.
          EnsmenuNotification.success(context, s.t('emailVerifyAlready'));
          await ref.read(authControllerProvider.notifier).refreshUser();
        case ResendVerificationResult.notFound:
          EnsmenuNotification.error(context, s.t('emailVerifyNotFound'));
      }
    } catch (_) {
      if (mounted) {
        EnsmenuNotification.error(context, s.t('emailVerifyFailed'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _startCooldown() {
    _lastSentAt = DateTime.now();
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(_cooldown, () {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    if (_dismissed || user == null || user.isEmailVerified) {
      return const SizedBox.shrink();
    }

    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final email = user.email;

    return Container(
      // Collapses with the widget when verified, so the caller needs no spacer.
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsetsDirectional.fromSTEB(13, 13, 13, 11),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(MenusHomeRadii.card),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(MenusHomeRadii.control),
            ),
            child: const Icon(
              Icons.mark_email_unread_outlined,
              size: 19,
              color: Color(0xFFB45309),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('emailNotVerifiedTitle'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    height: 1.25,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  s.t('emailNotVerifiedMessage').replaceAll('{email}', email),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton(
                      onPressed: _sending || _inCooldown
                          ? null
                          : () => _resend(email, locale, s),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB45309),
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            MenusHomeRadii.pill,
                          ),
                        ),
                      ),
                      child: _sending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(s.t('emailVerifyResend')),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _dismissed = true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            MenusHomeRadii.pill,
                          ),
                        ),
                      ),
                      child: Text(s.t('emailVerifyDismiss')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
