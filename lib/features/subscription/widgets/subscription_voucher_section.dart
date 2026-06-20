import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../models/voucher_models.dart';
import '../utils/format_egp_price.dart';
import 'subscription_ui_tokens.dart';

class SubscriptionVoucherSection extends StatefulWidget {
  const SubscriptionVoucherSection({
    super.key,
    required this.s,
    required this.billingCycle,
    required this.isProUser,
    required this.canUpgradeToPro,
    required this.appliedCode,
    required this.validation,
    required this.checking,
    required this.redeemLoading,
    required this.disabled,
    required this.onApply,
    required this.onClear,
    this.onRedeemDuration,
  });

  final AppStrings s;
  final String billingCycle;
  final bool isProUser;
  final bool canUpgradeToPro;
  final String? appliedCode;
  final VoucherValidationResult? validation;
  final bool checking;
  final bool redeemLoading;
  final bool disabled;
  final Future<void> Function(String code) onApply;
  final VoidCallback onClear;
  final Future<void> Function()? onRedeemDuration;

  @override
  State<SubscriptionVoucherSection> createState() =>
      _SubscriptionVoucherSectionState();
}

class _SubscriptionVoucherSectionState extends State<SubscriptionVoucherSection> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.appliedCode ?? '');
    _controller.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    setState(() {});
  }

  @override
  void didUpdateWidget(SubscriptionVoucherSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.appliedCode != oldWidget.appliedCode) {
      _controller.text = widget.appliedCode ?? '';
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onInputChanged);
    _controller.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !widget.disabled &&
      !widget.checking &&
      _controller.text.trim().isNotEmpty;

  String _formatDuration(VoucherValidationResult result) {
    final v = result.voucher;
    final value = v.durationValue?.toInt() ?? 0;
    if (v.durationUnit == 'days') {
      if (widget.s.isAr) {
        return '$value ${value == 1 ? 'يوم' : 'أيام'}';
      }
      return '$value day${value == 1 ? '' : 's'}';
    }
    if (widget.s.isAr) {
      return '$value ${value == 1 ? 'شهر' : 'أشهر'}';
    }
    return '$value month${value == 1 ? '' : 's'}';
  }

  String? _billingRestriction(String? cycle) {
    if (cycle == null || cycle == 'both') return null;
    if (cycle == 'monthly') return widget.s.t('voucherBillingMonthlyOnly');
    if (cycle == 'yearly') return widget.s.t('voucherBillingYearlyOnly');
    return null;
  }

  String _appliedDiscountText(VoucherValidationResult result) {
    final amount = formatEgpPrice(result.discountAmount ?? 0);
    final price = formatEgpPrice(result.discountedPrice ?? 0);
    final currency = widget.s.t('currencyEgp').trim();
    return widget.s
        .t('voucherAppliedDiscount')
        .replaceAll('{amount}', amount)
        .replaceAll('{price}', price)
        .replaceAll('{currency}', currency);
  }

  @override
  Widget build(BuildContext context) {
    final appliedCode = widget.appliedCode;
    final validation = widget.validation;
    final isDuration = validation?.voucher.isDuration ?? false;
    final isDiscount = validation?.voucher.isDiscount ?? false;
    final billingRestriction =
        _billingRestriction(validation?.voucher.billingCycle);
    final description = widget.isProUser
        ? widget.s.t('voucherSectionDescPro')
        : widget.s.t('voucherSectionDesc');

    return _VoucherShell(
      s: widget.s,
      description: description,
      child: appliedCode != null && validation != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(SubSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SubRadii.card),
                    border: Border.all(
                      color: AppColors.accentPurple.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _TypeChip(
                                  label: isDuration
                                      ? widget.s.t('voucherTypeDuration')
                                      : widget.s.t('voucherTypeDiscount'),
                                  icon: isDuration
                                      ? Icons.schedule_rounded
                                      : Icons.local_offer_outlined,
                                ),
                                if (billingRestriction != null)
                                  _RestrictionChip(label: billingRestriction),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              appliedCode,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: AppColors.accentPurple,
                              ),
                            ),
                            if (isDiscount &&
                                validation.discountAmount != null &&
                                validation.discountedPrice != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _appliedDiscountText(validation),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.35,
                                    ),
                              ),
                            ] else if (isDuration) ...[
                              const SizedBox(height: 6),
                              Text(
                                widget.s
                                    .t('voucherAppliedDuration')
                                    .replaceAll(
                                      '{value}',
                                      _formatDuration(validation),
                                    ),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.35,
                                    ),
                              ),
                            ],
                            if (isDiscount && widget.canUpgradeToPro) ...[
                              const SizedBox(height: 4),
                              Text(
                                widget.s.t('voucherDiscountPayHint'),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: AppColors.textSubtle,
                                      height: 1.3,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: widget.disabled || widget.redeemLoading
                            ? null
                            : widget.onClear,
                        tooltip: widget.s.t('voucherClear'),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
                if (isDuration && widget.onRedeemDuration != null) ...[
                  const SizedBox(height: SubSpacing.xs),
                  FilledButton.icon(
                    onPressed: widget.disabled || widget.redeemLoading
                        ? null
                        : () => widget.onRedeemDuration!(),
                    icon: widget.redeemLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.schedule_rounded, size: 20),
                    label: Text(
                      widget.redeemLoading
                          ? widget.s.t('voucherRedeeming')
                          : widget.s.t('voucherRedeemDuration'),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentPurple,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(SubRadii.card),
                      ),
                    ),
                  ),
                ],
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !widget.disabled && !widget.checking,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]')),
                      UpperCaseTextFormatter(),
                    ],
                    decoration: InputDecoration(
                      hintText: widget.s.t('voucherCodePlaceholder'),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SubRadii.card),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(SubRadii.card),
                        borderSide: BorderSide(color: AppColors.border),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: SubSpacing.xs),
                FilledButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentPurple,
                    minimumSize: const Size(88, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SubRadii.card),
                    ),
                  ),
                  child: widget.checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(widget.s.t('voucherApply')),
                ),
              ],
            ),
    );
  }

  Future<void> _submit() async {
    final code = _controller.text.trim();
    if (code.isEmpty) return;
    await widget.onApply(code);
  }
}

class _VoucherShell extends StatelessWidget {
  const _VoucherShell({
    required this.s,
    required this.child,
    this.description,
  });

  final AppStrings s;
  final Widget child;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SubSpacing.sm + 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accentPurple.withValues(alpha: 0.06),
            Colors.white,
            const Color(0xFFF5F3FF),
          ],
        ),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.2),
        ),
        boxShadow: SubShadows.card(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accentPurple.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.accentPurple,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.t('voucherSectionTitle'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
            ),
          ],
          const SizedBox(height: SubSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.accentPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.accentPurple),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.accentPurple,
            ),
          ),
        ],
      ),
    );
  }
}

class _RestrictionChip extends StatelessWidget {
  const _RestrictionChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFFB45309),
        ),
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
