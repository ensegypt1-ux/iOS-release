import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../models/payment_models.dart';
import '../providers/payment_providers.dart';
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
  late final WebViewController _controller;
  bool _handlingCallback = false;
  bool _loadingPage = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loadingPage = true),
          onPageFinished: (_) => setState(() => _loadingPage = false),
          onNavigationRequest: (request) {
            if (_isPaymentCallbackUrl(request.url)) {
              _handleCallbackUrl(request.url);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  bool _isPaymentCallbackUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final path = uri.path.toLowerCase();
    return path.contains('/payment/callback') ||
        path.contains('/payment/redirect');
  }

  Future<void> _handleCallbackUrl(String url) async {
    if (_handlingCallback) return;
    _handlingCallback = true;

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
            onPressed: () async {
              if (await _confirmClose() && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loadingPage || _handlingCallback)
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
