import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/security/recaptcha_config.dart';
import '../../theme/app_theme.dart';
import 'recaptcha_html.dart';

enum RecaptchaStatus { boot, idle, verified, rejected }

/// Imperative handle — mirrors web `RecaptchaGateHandle`.
class RecaptchaGateController {
  _CustomRecaptchaState? _state;
  String? _verificationToken;

  /// Last verified reCAPTCHA response token (for server-side verification).
  String? get verificationToken => _verificationToken;

  Future<bool> promptVerification() async {
    if (!kRecaptchaEnabled) return true;
    final state = _state;
    if (state == null) return false;
    return state.promptVerification();
  }

  void reset() {
    if (!kRecaptchaEnabled) return;
    _verificationToken = null;
    _state?.reset();
  }
}

/// On-demand reCAPTCHA gate — same flow as web `CustomRecaptcha` (mode: on-demand).
class CustomRecaptcha extends StatefulWidget {
  const CustomRecaptcha({
    super.key,
    required this.controller,
    required this.locale,
    required this.onVerifiedChange,
    this.silent = false,
  });

  final RecaptchaGateController controller;
  final String locale;
  final ValueChanged<bool> onVerifiedChange;

  /// Login: modal only on submit (no inline trust hint).
  final bool silent;

  @override
  State<CustomRecaptcha> createState() => _CustomRecaptchaState();
}

class _CustomRecaptchaState extends State<CustomRecaptcha> {
  RecaptchaStatus _status = RecaptchaStatus.boot;
  Timer? _rejectTimer;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(covariant CustomRecaptcha oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._state = null;
      widget.controller._state = this;
    }
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _rejectTimer?.cancel();
    super.dispose();
  }

  void _clearRejectTimer() {
    _rejectTimer?.cancel();
    _rejectTimer = null;
  }

  Future<bool> promptVerification() async {
    if (!kRecaptchaEnabled) return true;
    if (_status == RecaptchaStatus.verified) return true;
    if (!mounted) return false;

    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppStrings(widget.locale).t('recaptchaModalClose'),
      barrierColor: const Color(0x8C020617),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SizedBox.expand(
          child: _RecaptchaModal(
            locale: widget.locale,
            initialStatus: _status,
            onVerified: (token) => _handleVerified(dialogContext, token),
            onExpired: () => _handleExpired(dialogContext),
            onError: () => _handleError(dialogContext),
            onDismiss: () => Navigator.of(dialogContext).pop(false),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      },
    );

    return result == true || _status == RecaptchaStatus.verified;
  }

  void reset() {
    _clearRejectTimer();
    widget.controller._verificationToken = null;
    if (mounted) {
      setState(() => _status = RecaptchaStatus.idle);
    }
    widget.onVerifiedChange(false);
  }

  void _handleVerified(BuildContext dialogContext, String? token) {
    _clearRejectTimer();
    if (token != null && token.isNotEmpty) {
      widget.controller._verificationToken = token;
      if (mounted) {
        setState(() => _status = RecaptchaStatus.verified);
      }
      widget.onVerifiedChange(true);
      Navigator.of(dialogContext).pop(true);
      return;
    }

    _setRejected();
  }

  void _handleExpired(BuildContext dialogContext) {
    _clearRejectTimer();
    _setRejected();
  }

  void _handleError(BuildContext dialogContext) {
    _clearRejectTimer();
    if (mounted) {
      setState(() => _status = RecaptchaStatus.idle);
    }
    widget.onVerifiedChange(false);
  }

  void _setRejected() {
    if (!mounted) return;
    setState(() => _status = RecaptchaStatus.rejected);
    widget.onVerifiedChange(false);
    _rejectTimer = Timer(
      const Duration(milliseconds: kRecaptchaRejectResetMs),
      () {
        if (!mounted) return;
        setState(() {
          if (_status == RecaptchaStatus.rejected) {
            _status = RecaptchaStatus.idle;
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kRecaptchaEnabled) {
      return const SizedBox.shrink();
    }

    if (widget.silent) {
      return const SizedBox.shrink();
    }

    final s = AppStrings(widget.locale);
    final isVerified = _status == RecaptchaStatus.verified;

    if (isVerified) {
      return Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xCCF0FDF4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xB3A7F3D0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check, size: 14, color: Color(0xFF047857)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                s.t('recaptchaVerifiedHint'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF047857),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            Icons.shield_outlined,
            size: 13,
            color: AppColors.textSubtle.withValues(alpha: 0.9),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              s.t('recaptchaOnSubmit'),
              style: TextStyle(
                fontSize: 11,
                height: 1.45,
                color: AppColors.textSubtle.withValues(alpha: 0.95),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecaptchaModal extends StatefulWidget {
  const _RecaptchaModal({
    required this.locale,
    required this.initialStatus,
    required this.onVerified,
    required this.onExpired,
    required this.onError,
    required this.onDismiss,
  });

  final String locale;
  final RecaptchaStatus initialStatus;
  final void Function(String? token) onVerified;
  final VoidCallback onExpired;
  final VoidCallback onError;
  final VoidCallback onDismiss;

  @override
  State<_RecaptchaModal> createState() => _RecaptchaModalState();
}

class _RecaptchaModalState extends State<_RecaptchaModal> {
  late final WebViewController _controller;
  RecaptchaStatus _status = RecaptchaStatus.boot;
  bool _loading = false;
  bool _webviewReady = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus == RecaptchaStatus.verified
        ? RecaptchaStatus.idle
        : widget.initialStatus;

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'RecaptchaChannel',
        onMessageReceived: _onChannelMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted && _status == RecaptchaStatus.boot) {
              Future<void>.delayed(const Duration(seconds: 4), () {
                if (mounted && _status == RecaptchaStatus.boot) {
                  setState(() => _status = RecaptchaStatus.idle);
                }
              });
            }
          },
        ),
      )
      ..loadHtmlString(
        buildRecaptchaHtml(widget.locale),
        baseUrl: kRecaptchaHtmlBaseUrl.toString(),
      );
  }

  void _onChannelMessage(JavaScriptMessage message) {
    Map<String, dynamic>? data;
    try {
      data = jsonDecode(message.message) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = data['type'] as String?;
    switch (type) {
      case 'loaded':
        if (mounted) {
          setState(() {
            _status = RecaptchaStatus.idle;
            _webviewReady = true;
            _loading = false;
          });
        }
      case 'success':
        if (mounted) setState(() => _loading = false);
        widget.onVerified(data['token'] as String?);
      case 'expired':
        if (mounted) {
          setState(() {
            _loading = false;
            _status = RecaptchaStatus.rejected;
          });
          _resetWebRecaptcha();
        }
        widget.onExpired();
      case 'error':
        if (mounted) {
          setState(() {
            _loading = false;
            _status = RecaptchaStatus.idle;
          });
          _resetWebRecaptcha();
        }
        widget.onError();
    }
  }

  Future<void> _resetWebRecaptcha() async {
    if (!_webviewReady) return;
    await _controller.runJavaScript('resetRecaptcha();');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final isBoot = _status == RecaptchaStatus.boot;
    final isRejected = _status == RecaptchaStatus.rejected;
    final showLoader = isBoot || _loading;
    final isRtl = widget.locale == 'ar';

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Material(
        color: AppColors.background,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('recaptchaModalTitle'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.t('recaptchaModalSubtitle'),
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: widget.onDismiss,
                      icon: const Icon(Icons.close),
                      color: AppColors.textSecondary,
                      tooltip: s.t('recaptchaModalClose'),
                    ),
                  ],
                ),
              ),
              if (isRejected)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    s.t('recaptchaRejectedHint'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: Colors.white),
                    ),
                    Positioned.fill(
                      child: WebViewWidget(controller: _controller),
                    ),
                    if (showLoader)
                      Positioned.fill(
                        child: ColoredBox(
                          color: AppColors.background.withValues(alpha: 0.94),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: AppColors.accentPurple,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  isBoot
                                      ? s.t('recaptchaBoot')
                                      : s.t('recaptchaVerifying'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.accentPurple,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
