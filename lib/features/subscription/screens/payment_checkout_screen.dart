import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../theme/app_theme.dart';
import '../models/payment_models.dart';
import '../providers/payment_providers.dart';
import '../utils/payment_callback_security.dart';
import 'payment_result_screen.dart';

class PaymentCheckoutScreen extends ConsumerStatefulWidget {
  const PaymentCheckoutScreen({
    super.key,
    required this.checkoutUrl,
    required this.orderId,
  });

  final String checkoutUrl;
  final String orderId;

  @override
  ConsumerState<PaymentCheckoutScreen> createState() =>
      _PaymentCheckoutScreenState();
}

class _PaymentCheckoutScreenState extends ConsumerState<PaymentCheckoutScreen> {
  static const _loadTimeout = Duration(seconds: 45);

  late final WebViewController _controller;
  bool _handlingCallback = false;
  bool _loadingPage = true;
  String? _errorMessage;
  Timer? _loadTimeoutTimer;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!mounted || _handlingCallback) return;
            if (isAboutBlankUrl(url)) return;
            _loadTimeoutTimer?.cancel();
            _armLoadTimeout();
            setState(() {
              _loadingPage = true;
              _errorMessage = null;
            });
          },
          onPageFinished: (url) {
            if (!mounted || _handlingCallback) return;
            if (isAboutBlankUrl(url)) return;
            _loadTimeoutTimer?.cancel();
            setState(() {
              _loadingPage = false;
              _errorMessage = null;
            });
          },
          onWebResourceError: (error) {
            if (!mounted || _handlingCallback) return;
            // Ignore sub-frame / cancelled noise when possible.
            if (error.isForMainFrame == false) return;
            _loadTimeoutTimer?.cancel();
            final s = AppStrings(ref.read(localeProvider));
            setState(() {
              _loadingPage = false;
              _errorMessage = s.t('paymentCheckoutLoadError');
            });
          },
          onNavigationRequest: (request) {
            final url = request.url;

            if (isAboutBlankUrl(url)) {
              return NavigationDecision.navigate;
            }

            // Callbacks: ENS host + path only — never EasyKash-as-callback.
            if (isTrustedPaymentCallbackUrl(
              url,
              checkoutUrl: widget.checkoutUrl,
            )) {
              _handleCallbackUrl(url);
              return NavigationDecision.prevent;
            }

            // Callback path on a non-ENS host is never trusted.
            if (isPaymentCallbackPath(url)) {
              _showBlockedNavigation();
              return NavigationDecision.prevent;
            }

            if (isAllowedCheckoutNavigation(
              url,
              checkoutUrl: widget.checkoutUrl,
            )) {
              return NavigationDecision.navigate;
            }

            _showBlockedNavigation();
            return NavigationDecision.prevent;
          },
        ),
      );
    _startCheckoutLoad();
  }

  @override
  void dispose() {
    _loadTimeoutTimer?.cancel();
    super.dispose();
  }

  void _armLoadTimeout() {
    _loadTimeoutTimer?.cancel();
    _loadTimeoutTimer = Timer(_loadTimeout, () {
      if (!mounted || _handlingCallback || !_loadingPage) return;
      final s = AppStrings(ref.read(localeProvider));
      setState(() {
        _loadingPage = false;
        _errorMessage = s.t('paymentCheckoutTimeout');
      });
    });
  }

  void _showBlockedNavigation() {
    if (!mounted || _handlingCallback) return;
    _loadTimeoutTimer?.cancel();
    final s = AppStrings(ref.read(localeProvider));
    setState(() {
      _loadingPage = false;
      _errorMessage = s.t('paymentCheckoutBlockedNav');
    });
  }

  void _startCheckoutLoad() {
    _loadTimeoutTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _loadingPage = true;
      _errorMessage = null;
    });
    _armLoadTimeout();
    _controller.loadRequest(Uri.parse(widget.checkoutUrl));
  }

  Future<void> _handleCallbackUrl(String url) async {
    if (_handlingCallback) return;
    if (!isTrustedPaymentCallbackUrl(
      url,
      checkoutUrl: widget.checkoutUrl,
    )) {
      return;
    }

    _handlingCallback = true;
    _loadTimeoutTimer?.cancel();
    if (mounted) {
      setState(() {
        _loadingPage = true;
        _errorMessage = null;
      });
    }

    final uri = Uri.parse(url);
    final params = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      params[key] = value;
    });

    final s = AppStrings(ref.read(localeProvider));
    PaymentRedirectResult? result;
    String? errorMessage;

    try {
      final repo = ref.read(paymentRepositoryProvider);
      result = await repo.handlePaymentRedirect(params);
    } catch (e) {
      errorMessage = e.toString();
    }

    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaymentResultScreen(
          initialPhase: result == null
              ? PaymentResultPhase.failed
              : result.isSuccess
                  ? PaymentResultPhase.success
                  : result.isPending
                      ? PaymentResultPhase.pending
                      : PaymentResultPhase.failed,
          message: errorMessage ??
              (result?.isSuccess == true
                  ? s.t('paymentResultSuccessPro')
                  : result?.isPending == true
                      ? s.t('paymentResultPending')
                      : s.t('paymentResultFailed')),
          orderId: result?.orderId.isNotEmpty == true
              ? result!.orderId
              : widget.orderId,
          customerReference: params['customerReference'],
        ),
      ),
    );
  }

  Future<bool> _confirmClose() async {
    if (_errorMessage != null && !_handlingCallback) {
      return true;
    }
    final s = AppStrings(ref.read(localeProvider));
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('paymentCheckoutCloseTitle')),
        content: Text(s.t('paymentCheckoutCloseMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.t('paymentCheckoutLeave')),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  Future<void> _onClosePressed() async {
    if (await _confirmClose() && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmClose() && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.t('paymentCheckoutTitle')),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _onClosePressed,
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_errorMessage != null)
              ColoredBox(
                color: AppColors.background,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 40,
                          color: AppColors.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: _onClosePressed,
                              child: Text(s.t('paymentCheckoutLeave')),
                            ),
                            const SizedBox(width: 12),
                            FilledButton(
                              onPressed: _startCheckoutLoad,
                              child: Text(s.t('paymentCheckoutRetry')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_loadingPage || _handlingCallback)
              const ColoredBox(
                color: Color(0x88FFFFFF),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
