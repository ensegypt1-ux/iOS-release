import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../theme/app_theme.dart';
import '../models/payment_models.dart';
import '../providers/payment_providers.dart';
import '../providers/subscription_providers.dart';
import '../utils/phone_payment_format.dart';
import '../widgets/subscription_ui_tokens.dart';

class PaymentResultScreen extends ConsumerStatefulWidget {
  const PaymentResultScreen({
    super.key,
    required this.initialPhase,
    required this.message,
    required this.orderId,
    this.customerReference,
  });

  final PaymentResultPhase initialPhase;
  final String message;
  final String orderId;
  final String? customerReference;

  @override
  ConsumerState<PaymentResultScreen> createState() =>
      _PaymentResultScreenState();
}

class _PaymentResultScreenState extends ConsumerState<PaymentResultScreen> {
  late PaymentResultPhase _phase;
  late String _message;
  bool _recovering = false;

  @override
  void initState() {
    super.initState();
    _phase = widget.initialPhase;
    _message = widget.message;
    if (_phase == PaymentResultPhase.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSubscription());
    }
  }

  Future<void> _refreshSubscription() async {
    await ref.read(authControllerProvider.notifier).refreshUser();
    ref.invalidate(subscriptionPageDataProvider);
  }

  Future<void> _recover() async {
    final s = AppStrings(ref.read(localeProvider));
    setState(() {
      _recovering = true;
      _phase = PaymentResultPhase.loading;
      _message = s.t('paymentResultChecking');
    });

    final orderId = parseOrderIdFromCustomerReference(widget.customerReference) ??
        widget.orderId;

    try {
      await ref.read(paymentRepositoryProvider).recoverPayment(
            orderId: orderId.isNotEmpty ? orderId : null,
          );
      await _refreshSubscription();
      if (!mounted) return;
      setState(() {
        _phase = PaymentResultPhase.success;
        _message = s.t('paymentResultSuccessPro');
        _recovering = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = PaymentResultPhase.failed;
        _message = s.t('paymentResultFailedStatus');
        _recovering = false;
      });
    }
  }

  Color _messageColor(BuildContext context) {
    return switch (_phase) {
      PaymentResultPhase.success => AppColors.success,
      PaymentResultPhase.pending => Colors.amber.shade800,
      PaymentResultPhase.failed => Theme.of(context).colorScheme.error,
      PaymentResultPhase.loading => AppColors.textSecondary,
    };
  }

  IconData _icon() {
    return switch (_phase) {
      PaymentResultPhase.success => Icons.check_circle_outline_rounded,
      PaymentResultPhase.pending => Icons.schedule_rounded,
      PaymentResultPhase.failed => Icons.error_outline_rounded,
      PaymentResultPhase.loading => Icons.hourglass_top_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: AppBar(
        backgroundColor: AppColors.pageBackground,
        title: Text(s.t('paymentResultTitle')),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(SubSpacing.lg),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SubRadii.card),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(SubSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _icon(),
                            size: 48,
                            color: _messageColor(context),
                          ),
                          const SizedBox(height: SubSpacing.md),
                          Text(
                            s.t('paymentResultTitle'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: SubSpacing.sm),
                          if (_phase == PaymentResultPhase.loading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: CircularProgressIndicator(),
                            )
                          else
                            Text(
                              _message,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: _messageColor(context),
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          if (_phase == PaymentResultPhase.success) ...[
                            const SizedBox(height: SubSpacing.sm),
                            Text(
                              s.t('yourPlanUpdateHint'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_phase == PaymentResultPhase.failed && !_recovering)
                  OutlinedButton(
                    onPressed: _recover,
                    child: Text(s.t('paymentRecoverCta')),
                  ),
                if (_phase == PaymentResultPhase.failed && !_recovering)
                  const SizedBox(height: SubSpacing.sm),
                FilledButton(
                  onPressed: _phase == PaymentResultPhase.loading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(s.t('paymentBackToApp')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
