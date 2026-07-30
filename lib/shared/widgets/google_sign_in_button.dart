import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../config/env.dart';
import '../../core/auth/google_play_services_checker.dart';
import '../../core/auth/google_sign_in_user_message.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/owner_api_client.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../shared/widgets/ensmenu_notification.dart';
import '../../theme/app_theme.dart';
import 'google_play_services_dialog.dart';

class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({
    super.key,
    this.disabled = false,
    this.showDivider = true,
  });

  final bool disabled;
  final bool showDivider;

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _loading = false;
  final _playServicesChecker = GooglePlayServicesChecker();

  Future<void> _showPlayServicesDialog(GooglePlayServicesIssue issue) async {
    if (!mounted) return;
    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);
    await showGooglePlayServicesDialog(
      context: context,
      issue: issue,
      strings: s,
      onResolve: _playServicesChecker.tryResolve,
    );
  }

  Future<bool> _ensurePlayServicesReady() async {
    final status = await _playServicesChecker.check();
    if (status.isReady) return true;

    await _showPlayServicesDialog(status.issue!);
    return false;
  }

  void _showGoogleSignInFailed(
    AppStrings s,
    String locale, [
    String? rawMessage,
  ]) {
    if (!mounted) return;
    final message = googleSignInUserMessage(locale, raw: rawMessage);
    EnsmenuNotification.error(
      context,
      message,
      duration: const Duration(seconds: 5),
    );
  }

  Future<void> _handlePress() async {
    if (_loading || widget.disabled) return;

    final locale = ref.read(localeProvider);
    final s = AppStrings(locale);

    setState(() => _loading = true);
    try {
      if (!await _ensurePlayServicesReady()) {
        return;
      }

      await ref.read(authControllerProvider.notifier).loginWithGoogle();

      if (!mounted) return;
      final auth = ref.read(authControllerProvider);
      if (auth.status != AuthStatus.authenticated || auth.session == null) {
        _showGoogleSignInFailed(s, locale);
        return;
      }

      EnsmenuNotification.success(context, s.t('loginSuccess'));
    } on GooglePlayServicesNotAvailable catch (e) {
      await _showPlayServicesDialog(e.issue);
    } on GoogleSignInException catch (e) {
      _showGoogleSignInFailed(s, locale, e.description);
    } on ApiException catch (e) {
      _showGoogleSignInFailed(s, locale, e.message);
    } catch (e) {
      _showGoogleSignInFailed(s, locale, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kGoogleSignInEnabled) {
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
          _AuthSocialDivider(label: s.t('orLoginWith')),
          const SizedBox(height: 14),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: OutlinedButton(
            onPressed: isBusy ? null : _handlePress,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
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
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const _GoogleGIcon(size: 18),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          s.t('continueWithGoogle'),
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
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

class _AuthSocialDivider extends StatelessWidget {
  const _AuthSocialDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(height: 1, color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const Expanded(child: Divider(height: 1, color: AppColors.border)),
      ],
    );
  }
}

class _GoogleGIcon extends StatelessWidget {
  const _GoogleGIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.22;

    void arc(Color color, double start, double sweep) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromLTWH(stroke / 2, stroke / 2, w - stroke, h - stroke),
        start,
        sweep,
        false,
        paint,
      );
    }

    arc(const Color(0xFFEA4335), -0.4, 1.6);
    arc(const Color(0xFFFBBC05), 1.2, 1.2);
    arc(const Color(0xFF34A853), 2.4, 1.2);
    arc(const Color(0xFF4285F4), 3.6, 1.4);

    final bar = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.52, h * 0.48),
      Offset(w * 0.88, h * 0.48),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
