import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/owner_api_client.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../shared/widgets/ensmenu_notification.dart';
import '../../theme/app_theme.dart';

/// Shown only when `APPLE_SIGN_IN_ENABLED=true` and the platform supports Apple.
/// Hidden by default so a non-functional control is never displayed.
class AppleSignInButton extends ConsumerStatefulWidget {
  const AppleSignInButton({
    super.key,
    this.disabled = false,
    this.showDivider = false,
  });

  final bool disabled;
  final bool showDivider;

  @override
  ConsumerState<AppleSignInButton> createState() => _AppleSignInButtonState();
}

class _AppleSignInButtonState extends ConsumerState<AppleSignInButton> {
  bool _loading = false;
  bool? _available;

  @override
  void initState() {
    super.initState();
    _resolveAvailability();
  }

  Future<void> _resolveAvailability() async {
    if (!kAppleSignInEnabled) {
      if (mounted) setState(() => _available = false);
      return;
    }
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      if (mounted) setState(() => _available = false);
      return;
    }
    final available =
        await ref.read(appleAuthServiceProvider).isAvailable();
    if (mounted) setState(() => _available = available);
  }

  Future<void> _handlePress() async {
    if (_loading || widget.disabled) return;
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);

    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).loginWithApple();
      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (auth.status != AuthStatus.authenticated || auth.session == null) {
        EnsmenuNotification.error(context, s.t('loginWithAppleFailed'));
        return;
      }
      EnsmenuNotification.success(context, s.t('loginSuccess'));
    } on ApiException catch (e) {
      if (mounted) {
        EnsmenuNotification.error(
          context,
          e.message.isNotEmpty ? e.message : s.t('loginWithAppleFailed'),
        );
      }
    } catch (e) {
      if (mounted) {
        EnsmenuNotification.error(context, s.t('loginWithAppleFailed'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kAppleSignInEnabled || _available != true) {
      return const SizedBox.shrink();
    }

    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final authLoading = ref.watch(
      authControllerProvider.select((a) => a.isLoading),
    );
    final isBusy = _loading || authLoading || widget.disabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showDivider) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(child: Divider(height: 1, color: AppColors.border)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  s.t('orLoginWith'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
              const Expanded(child: Divider(height: 1, color: AppColors.border)),
            ],
          ),
          const SizedBox(height: 14),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: OutlinedButton(
            onPressed: isBusy ? null : _handlePress,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.black54,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.button),
              ),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: isBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.apple, size: 20, color: Colors.white),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          s.t('continueWithApple'),
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
