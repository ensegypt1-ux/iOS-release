import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../../subscription/models/inferred_subscription_payment.dart';
import '../../subscription/models/subscription_details.dart';
import '../../subscription/providers/subscription_providers.dart';
import '../../subscription/utils/format_egp_price.dart';
import '../../subscription/widgets/subscription_ui_tokens.dart';

class PaymentHistoryScreen extends ConsumerWidget {
  const PaymentHistoryScreen({
    super.key,
    required this.menuId,
    required this.fallbackRoute,
  });

  final int menuId;
  final String fallbackRoute;

  String _formatDate(DateTime? date, String locale) {
    if (date == null) return '—';
    final pattern = locale == 'ar' ? 'd MMM yyyy' : 'MMM d, yyyy';
    return DateFormat(pattern, locale).format(date.toLocal());
  }

  String _planLabel(SubscriptionDetails? sub, AppStrings s) {
    final name = sub?.resolvedPlanName ?? '';
    final key = name.toLowerCase().trim();
    return switch (key) {
      'free' => s.t('planFree'),
      'pro' => s.t('planPro'),
      _ => name.isNotEmpty ? name : s.t('planFree'),
    };
  }

  String _billingLabel(String? cycle, AppStrings s) {
    final key = cycle?.toLowerCase().trim();
    return switch (key) {
      'monthly' => s.t('monthly'),
      'yearly' => s.t('yearly'),
      _ => cycle?.isNotEmpty == true ? cycle! : '—',
    };
  }

  String _statusLabel(String? status, AppStrings s) {
    if (status == null || status.trim().isEmpty) return '—';
    final key = status.toLowerCase().trim();
    return switch (key) {
      'active' => s.t('active'),
      'paused' => s.t('paused'),
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final isRtl = locale == 'ar';
    final pageAsync = ref.watch(subscriptionPageDataProvider);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FC),
        appBar: NestedScreenAppBar(
          backgroundColor: AppColors.background,
          fallbackRoute: fallbackRoute,
          title: Text(
            s.t('paymentHistoryTitle'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: SubSpacing.xs),
              child: LocaleToggle(compact: true),
            ),
          ],
        ),
        body: pageAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorBody(
            message: error.toString(),
            retryLabel: s.t('retry'),
            onRetry: () => ref.invalidate(subscriptionPageDataProvider),
          ),
          data: (data) {
            final subscription = data.subscription;
            final inferredPayment =
                InferredSubscriptionPayment.fromActiveSubscription(
              subscription,
            );
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(subscriptionPageDataProvider);
                await ref.read(subscriptionPageDataProvider.future);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(SubSpacing.md),
                children: [
                  Text(
                    s.t('paymentHistorySubtitle'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                  ),
                  const SizedBox(height: SubSpacing.md),
                  if (subscription != null) ...[
                    Text(
                      s.t('paymentHistoryCurrentPlan'),
                      style: subSectionLabel(context),
                    ),
                    const SizedBox(height: SubSpacing.xs),
                    _CurrentSubscriptionCard(
                      s: s,
                      planLabel: _planLabel(subscription, s),
                      statusLabel: _statusLabel(subscription.status, s),
                      billingLabel:
                          _billingLabel(subscription.billingCycle, s),
                      renewalDate:
                          _formatDate(subscription.endDate, locale),
                      amount: subscription.amount,
                      maxMenus: subscription.maxMenus,
                    ),
                    const SizedBox(height: SubSpacing.lg),
                  ],
                  if (inferredPayment != null) ...[
                    Text(
                      s.t('paymentHistorySectionTitle'),
                      style: subSectionLabel(context),
                    ),
                    const SizedBox(height: SubSpacing.xs),
                    Text(
                      s.t('paymentHistoryInferredNote'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                    ),
                    const SizedBox(height: SubSpacing.sm),
                    _InferredPaymentCard(
                      s: s,
                      payment: inferredPayment,
                      planLabel: _planLabel(subscription, s),
                      billingLabel:
                          _billingLabel(inferredPayment.billingCycle, s),
                      paidAtLabel: _formatDate(inferredPayment.paidAt, locale),
                    ),
                  ] else
                    _EmptyHistoryCard(
                      title: s.t('paymentHistoryEmptyTitle'),
                      message: s.t('paymentHistoryEmptyMessage'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CurrentSubscriptionCard extends StatelessWidget {
  const _CurrentSubscriptionCard({
    required this.s,
    required this.planLabel,
    required this.statusLabel,
    required this.billingLabel,
    required this.renewalDate,
    this.amount,
    this.maxMenus,
  });

  final AppStrings s;
  final String planLabel;
  final String statusLabel;
  final String billingLabel;
  final String renewalDate;
  final double? amount;
  final int? maxMenus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SubSpacing.sm + 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border),
        boxShadow: SubShadows.card(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 20,
                  color: AppColors.accentPurple,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  planLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SubSpacing.sm),
          _DetailRow(label: s.t('billingCycle'), value: billingLabel),
          _DetailRow(label: s.t('renewalDate'), value: renewalDate),
          if (maxMenus != null)
            _DetailRow(label: s.t('maxMenusLabel'), value: '$maxMenus'),
          if (amount != null && amount! > 0)
            _DetailRow(
              label: s.t('paymentHistoryAmount'),
              value: '${formatEgpPrice(amount!)}${s.t('currencyEgp')}',
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InferredPaymentCard extends StatelessWidget {
  const _InferredPaymentCard({
    required this.s,
    required this.payment,
    required this.planLabel,
    required this.billingLabel,
    required this.paidAtLabel,
  });

  final AppStrings s;
  final InferredSubscriptionPayment payment;
  final String planLabel;
  final String billingLabel;
  final String paidAtLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SubSpacing.sm + 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border),
        boxShadow: SubShadows.card(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 20,
                  color: Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  planLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  s.t('paymentHistoryStatusPaid'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: SubSpacing.sm),
          _DetailRow(label: s.t('paymentHistoryPaymentDate'), value: paidAtLabel),
          _DetailRow(label: s.t('billingCycle'), value: billingLabel),
          _DetailRow(
            label: s.t('paymentHistoryAmount'),
            value: '${formatEgpPrice(payment.amount)}${s.t('currencyEgp')}',
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  const _EmptyHistoryCard({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: SubSpacing.md,
        vertical: SubSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.history_rounded,
            size: 40,
            color: AppColors.textSubtle.withValues(alpha: 0.7),
          ),
          const SizedBox(height: SubSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SubSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: SubSpacing.sm),
            FilledButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      ),
    );
  }
}
