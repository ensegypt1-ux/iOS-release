import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../utils/format_egp_price.dart';
import 'subscription_ui_tokens.dart';

enum ProBillingChoice { monthly, yearly }

/// SaaS-style billing period control with clear selected state, dual-line
/// labels, and optional yearly savings badge.
class ProBillingToggle extends StatefulWidget {
  const ProBillingToggle({
    super.key,
    required this.billingChoice,
    required this.onBillingChange,
    required this.priceMonthly,
    required this.priceYearly,
    required this.s,
    this.firstMonthlyPrice,
    this.firstYearlyPrice,
    this.large = false,
    this.compact = false,
  });

  final ProBillingChoice billingChoice;
  final ValueChanged<ProBillingChoice> onBillingChange;
  final double priceMonthly;
  final double priceYearly;
  final double? firstMonthlyPrice;
  final double? firstYearlyPrice;
  final AppStrings s;
  final bool large;
  final bool compact;

  @override
  State<ProBillingToggle> createState() => _ProBillingToggleState();
}

class _ProBillingToggleState extends State<ProBillingToggle> {
  ProBillingChoice get billingChoice => widget.billingChoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthlyDisplay = widget.firstMonthlyPrice ?? widget.priceMonthly;
    final yearlyDisplay = widget.firstYearlyPrice ?? widget.priceYearly;
    final baseDisplay =
        billingChoice == ProBillingChoice.monthly ? monthlyDisplay : yearlyDisplay;
    final perLabel = billingChoice == ProBillingChoice.monthly
        ? widget.s.t('perMonth')
        : widget.s.t('perYear');

    final showFirstMonthOffer = billingChoice == ProBillingChoice.monthly &&
        widget.firstMonthlyPrice != null &&
        widget.firstMonthlyPrice! > 0 &&
        widget.firstMonthlyPrice! < widget.priceMonthly;
    final showFirstYearOffer = billingChoice == ProBillingChoice.yearly &&
        widget.firstYearlyPrice != null &&
        widget.firstYearlyPrice! > 0 &&
        widget.firstYearlyPrice! < widget.priceYearly;

    final savingsPercent = _yearlySavingsPercent(
      widget.priceMonthly,
      widget.priceYearly,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.compact) ...[
          Text(
            widget.s.t('billingPeriodTitle'),
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 6),
        ],
        if (!widget.compact) ...[
          Text(
            widget.s.t('billingPeriodTitle'),
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: widget.large ? 15 : 14,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
          SizedBox(height: widget.large ? SubSpacing.sm : SubSpacing.xs),
        ],
        _BillingPeriodSelector(
          billingChoice: billingChoice,
          onBillingChange: widget.onBillingChange,
          s: widget.s,
          monthlyPrice: monthlyDisplay,
          yearlyPrice: yearlyDisplay,
          yearlySavingsPercent: savingsPercent,
          dense: widget.compact,
        ),
        if (!widget.compact) ...[
          SizedBox(height: widget.large ? SubSpacing.md : SubSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatEgpPrice(baseDisplay),
                style: widget.large
                    ? subPriceValue(context).copyWith(fontSize: 30)
                    : subPriceValue(context),
              ),
              const SizedBox(width: 4),
              Text(
                '${widget.s.t('currencyEgp')}$perLabel',
                style: subPriceSuffix(context),
              ),
            ],
          ),
          if (showFirstMonthOffer) ...[
            const SizedBox(height: SubSpacing.xxs),
            Text(
              widget.s
                  .t('monthlyPriceBeforeDiscount')
                  .replaceAll('{price}', formatEgpPrice(widget.priceMonthly))
                  .replaceAll('{currency}', widget.s.t('currencyEgp')),
              style: theme.textTheme.labelSmall?.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppColors.textSubtle,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.s
                    .t('proFirstMonthlyOffer')
                    .replaceAll('{price}', formatEgpPrice(widget.priceMonthly))
                    .replaceAll('{currency}', widget.s.t('currencyEgp')),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          ],
          if (showFirstYearOffer) ...[
            const SizedBox(height: SubSpacing.xxs),
            Text(
              widget.s
                  .t('yearlyPriceBeforeDiscount')
                  .replaceAll('{price}', formatEgpPrice(widget.priceYearly))
                  .replaceAll('{currency}', widget.s.t('currencyEgp')),
              style: theme.textTheme.labelSmall?.copyWith(
                decoration: TextDecoration.lineThrough,
                color: AppColors.textSubtle,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.s.t('proFirstYearlyOffer'),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

int? _yearlySavingsPercent(double monthly, double yearly) {
  if (monthly <= 0 || yearly <= 0) return null;
  final annualized = monthly * 12;
  if (yearly >= annualized) return null;
  return (((annualized - yearly) / annualized) * 100).round();
}

class _BillingPeriodSelector extends StatelessWidget {
  const _BillingPeriodSelector({
    required this.billingChoice,
    required this.onBillingChange,
    required this.s,
    required this.monthlyPrice,
    required this.yearlyPrice,
    this.yearlySavingsPercent,
    this.dense = false,
  });

  final ProBillingChoice billingChoice;
  final ValueChanged<ProBillingChoice> onBillingChange;
  final AppStrings s;
  final double monthlyPrice;
  final double yearlyPrice;
  final int? yearlySavingsPercent;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final trackHeight = dense ? 44.0 : 48.0;
    final radius = dense ? 12.0 : 14.0;
    final inset = dense ? 3.0 : 4.0;

    return Semantics(
      label: s.t('billingPeriodTitle'),
      child: Container(
        height: trackHeight,
        padding: EdgeInsets.all(inset),
        decoration: BoxDecoration(
          color: AppColors.pageBackground,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.9),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final innerWidth = constraints.maxWidth;
            final segmentWidth = innerWidth / 2;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedPositionedDirectional(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  start: billingChoice == ProBillingChoice.monthly
                      ? 0
                      : segmentWidth,
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(radius - inset),
                      border: Border.all(
                        color: AppColors.accentPurple.withValues(alpha: 0.18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                          spreadRadius: -1,
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    _BillingSegment(
                      title: s.t('monthly'),
                      priceHint:
                          '${formatEgpPrice(monthlyPrice)}${s.t('currencyEgp')}${s.t('perMonth')}',
                      selected: billingChoice == ProBillingChoice.monthly,
                      dense: dense,
                      onTap: () {
                        if (billingChoice != ProBillingChoice.monthly) {
                          HapticFeedback.selectionClick();
                          onBillingChange(ProBillingChoice.monthly);
                        }
                      },
                    ),
                    _BillingSegment(
                      title: s.t('yearly'),
                      priceHint:
                          '${formatEgpPrice(yearlyPrice)}${s.t('currencyEgp')}${s.t('perYear')}',
                      selected: billingChoice == ProBillingChoice.yearly,
                      dense: dense,
                      savingsBadge: yearlySavingsPercent != null
                          ? s
                              .t('billingYearlySavings')
                              .replaceAll('{percent}', '$yearlySavingsPercent')
                          : null,
                      onTap: () {
                        if (billingChoice != ProBillingChoice.yearly) {
                          HapticFeedback.selectionClick();
                          onBillingChange(ProBillingChoice.yearly);
                        }
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BillingSegment extends StatefulWidget {
  const _BillingSegment({
    required this.title,
    required this.priceHint,
    required this.selected,
    required this.onTap,
    this.dense = false,
    this.savingsBadge,
  });

  final String title;
  final String priceHint;
  final bool selected;
  final VoidCallback onTap;
  final bool dense;
  final String? savingsBadge;

  @override
  State<_BillingSegment> createState() => _BillingSegmentState();
}

class _BillingSegmentState extends State<_BillingSegment> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleSize = widget.dense ? 12.5 : 13.5;
    final priceHintSize = widget.dense ? 10.0 : 10.5;

    final titleColor = widget.selected
        ? AppColors.textPrimary
        : AppColors.textSecondary.withValues(alpha: _pressed ? 0.95 : 0.82);
    final priceHintColor = widget.selected
        ? AppColors.textSecondary
        : AppColors.textSubtle.withValues(alpha: _pressed ? 0.95 : 0.85);

    return Expanded(
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: '${widget.title}. ${widget.priceHint}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            borderRadius: BorderRadius.circular(12),
            splashColor: AppColors.accentPurple.withValues(alpha: 0.08),
            highlightColor: AppColors.accentPurple.withValues(alpha: 0.05),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.dense ? 6 : 8,
                vertical: widget.dense ? 2 : 4,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontSize: titleSize,
                            fontWeight:
                                widget.selected ? FontWeight.w800 : FontWeight.w600,
                            letterSpacing: -0.15,
                            color: titleColor,
                            height: 1.1,
                          ),
                        ),
                      ),
                      if (widget.savingsBadge != null) ...[
                        const SizedBox(width: 4),
                        _SavingsBadge(
                          label: widget.savingsBadge!,
                          selected: widget.selected,
                          dense: widget.dense,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: widget.dense ? 1 : 2),
                  Text(
                    widget.priceHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: priceHintSize,
                      fontWeight: FontWeight.w500,
                      color: priceHintColor,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavingsBadge extends StatelessWidget {
  const _SavingsBadge({
    required this.label,
    required this.selected,
    required this.dense,
  });

  final String label;
  final bool selected;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 5 : 6,
        vertical: dense ? 1 : 2,
      ),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.accentPurple.withValues(alpha: 0.12)
            : AppColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: dense ? 9 : 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
          color: selected ? AppColors.accentPurple : AppColors.success,
          height: 1,
        ),
      ),
    );
  }
}

class ProPriceDisplay extends StatelessWidget {
  const ProPriceDisplay({
    super.key,
    required this.price,
    required this.suffix,
  });

  final double price;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(formatEgpPrice(price), style: subPriceValue(context)),
        const SizedBox(width: 4),
        Text(suffix, style: subPriceSuffix(context)),
      ],
    );
  }
}

String formatMonthlyPrice(AppStrings s, double price) {
  return '${formatEgpPrice(price)}${s.t('currencyEgp')}${s.t('perMonth')}';
}

String formatYearlyPrice(AppStrings s, double price) {
  return '${formatEgpPrice(price)}${s.t('currencyEgp')}${s.t('perYear')}';
}
