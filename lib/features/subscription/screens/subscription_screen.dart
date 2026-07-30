import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../shared/widgets/locale_toggle.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../shared/widgets/responsive_content.dart';
import '../../../theme/app_theme.dart';
import '../data/pricing_comparison_data.dart';
import '../data/voucher_repository.dart';
import '../models/payment_models.dart';
import '../models/subscription_details.dart';
import '../models/voucher_models.dart';
import '../providers/payment_providers.dart';
import '../providers/subscription_providers.dart';
import '../providers/voucher_providers.dart';
import '../screens/payment_checkout_screen.dart';
import '../screens/payment_result_screen.dart';
import '../utils/extra_menu_pricing.dart';
import '../utils/format_egp_price.dart';
import '../utils/payment_callback_security.dart';
import '../utils/phone_payment_format.dart';
import '../utils/pro_pricing_resolver.dart';
import '../widgets/compact_current_plan_chip.dart';
import '../widgets/phone_verification_sheet.dart';
import '../widgets/premium_toast.dart';
import '../widgets/pricing_comparison_table.dart';
import '../widgets/pricing_custom_plan_card.dart';
import '../widgets/pricing_pro_conversion_card.dart';
import '../widgets/pricing_screen_header.dart';
import '../widgets/pro_billing_toggle.dart';
import '../widgets/subscription_compact_cta.dart';
import '../widgets/subscription_extra_menus_section.dart';
import '../widgets/subscription_progress_card.dart';
import '../widgets/subscription_ui_tokens.dart';
import '../widgets/subscription_voucher_section.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../shared/widgets/ensmenu_notification.dart';

/// Owner subscription / pricing screen.
class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  ProBillingChoice _proBillingChoice = ProBillingChoice.monthly;
  bool _payLoading = false;
  bool _featuresExpanded = false;
  String? _appliedVoucherCode;
  VoucherValidationResult? _voucherValidation;
  bool _voucherChecking = false;
  bool _voucherRedeemLoading = false;
  int _extraMenusQuantity = 1;
  bool _extraMenusLoading = false;
  bool _downgradeLoading = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(firebaseAnalyticsServiceProvider).logSubscriptionViewed(),
    );
  }

  void _clearVoucher() {
    setState(() {
      _appliedVoucherCode = null;
      _voucherValidation = null;
    });
  }

  ProBillingChoice _billingChoiceForVoucher({
    required bool isProUser,
    required bool canUpgradeToPro,
    required SubscriptionDetails? subscription,
  }) {
    if (isProUser && !canUpgradeToPro) {
      final cycle = subscription?.billingCycle?.toLowerCase().trim();
      if (cycle == 'yearly') return ProBillingChoice.yearly;
      if (cycle == 'monthly') return ProBillingChoice.monthly;
    }
    return _proBillingChoice;
  }

  Future<void> _applyVoucher(
    String code, {
    required bool isProUser,
    required bool canUpgradeToPro,
    required SubscriptionDetails? subscription,
  }) async {
    if (_voucherChecking || _payLoading) return;

    final s = AppStrings(ref.read(localeProvider));
    final billing = _billingChoiceForVoucher(
      isProUser: isProUser,
      canUpgradeToPro: canUpgradeToPro,
      subscription: subscription,
    );
    setState(() => _voucherChecking = true);
    try {
      final result = await ref
          .read(voucherRepositoryProvider)
          .validateVoucher(code: code, billingCycle: billing);
      if (!mounted) return;

      if (result == null) {
        _clearVoucher();
        showPremiumToast(context, s.t('voucherInvalid'));
        return;
      }

      if (result.voucher.isDiscount && isProUser && !canUpgradeToPro) {
        _clearVoucher();
        showPremiumToast(context, s.t('voucherDiscountRequiresUpgrade'));
        return;
      }

      setState(() {
        _appliedVoucherCode = code.toUpperCase();
        _voucherValidation = result;
      });
    } on VoucherServiceUnavailableException {
      if (!mounted) return;
      _clearVoucher();
      showPremiumToast(context, s.t('voucherUnavailable'));
    } on ApiException catch (e) {
      if (!mounted) return;
      _clearVoucher();
      showPremiumToast(context, e.message);
    } catch (e) {
      if (!mounted) return;
      _clearVoucher();
      showPremiumToast(context, e.toString());
    } finally {
      if (mounted) setState(() => _voucherChecking = false);
    }
  }

  Future<void> _redeemDurationVoucher() async {
    final code = _appliedVoucherCode;
    if (code == null || _voucherRedeemLoading) return;

    final s = AppStrings(ref.read(localeProvider));
    setState(() => _voucherRedeemLoading = true);
    try {
      final result = await ref
          .read(voucherRepositoryProvider)
          .redeemDurationVoucher(code: code);
      if (!mounted) return;

      if (!result.success) {
        showPremiumToast(context, result.message ?? s.t('voucherInvalid'));
        return;
      }

      showPremiumToast(
        context,
        result.extended
            ? s.t('voucherRedeemExtended')
            : s.t('voucherRedeemSuccess'),
      );
      _clearVoucher();
      await ref.read(authControllerProvider.notifier).refreshUser();
      ref.invalidate(subscriptionPageDataProvider);
    } on VoucherServiceUnavailableException {
      if (!mounted) return;
      showPremiumToast(context, s.t('voucherUnavailable'));
    } on ApiException catch (e) {
      if (mounted) showPremiumToast(context, e.message);
    } catch (e) {
      if (mounted) showPremiumToast(context, e.toString());
    } finally {
      if (mounted) setState(() => _voucherRedeemLoading = false);
    }
  }

  bool get _hasDurationVoucher =>
      _appliedVoucherCode != null &&
      _voucherValidation?.voucher.isDuration == true;

  bool get _hasDiscountVoucher =>
      _appliedVoucherCode != null &&
      _voucherValidation?.voucher.isDiscount == true;

  void _onBillingChange(ProBillingChoice choice) {
    setState(() {
      _proBillingChoice = choice;
      _appliedVoucherCode = null;
      _voucherValidation = null;
    });
  }

  Future<void> _startProUpgrade({required ResolvedProPricing pricing}) async {
    if (_payLoading || _hasDurationVoucher) return;

    final s = AppStrings(ref.read(localeProvider));
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    if (!context.mounted) return;
    final gateOk = await showPhoneVerificationForPayment(context, ref);
    if (!gateOk || !mounted) return;

    final freshUser = ref.read(authControllerProvider).user;
    if (freshUser == null) return;

    final name = freshUser.name.trim();
    final phone = formatPhoneForPaymentGateway(
      freshUser.phoneNumber?.trim() ?? '',
    );
    if (name.isEmpty || phone.isEmpty) {
      if (!mounted) return;
      showPremiumToast(context, s.t('payProError'));
      return;
    }

    final expectedAmount = _hasDiscountVoucher
        ? (_voucherValidation?.discountedPrice?.toDouble() ??
              pricing.checkoutAmountFor(_proBillingChoice))
        : pricing.checkoutAmountFor(_proBillingChoice);

    setState(() => _payLoading = true);
    try {
      final voucherCode = _hasDiscountVoucher ? _appliedVoucherCode : null;
      final result = await ref
          .read(paymentRepositoryProvider)
          .initiateProSubscription(
            billing: _proBillingChoice,
            name: name,
            mobile: phone,
            email: paymentEmailForGateway(
              email: freshUser.email,
              userId: freshUser.id,
              phone: freshUser.phoneNumber,
            ),
            voucherCode: voucherCode,
          );

      if (!mounted) return;

      if ((result.amount - expectedAmount).abs() > 0.01) {
        final billingLabel = _proBillingChoice == ProBillingChoice.monthly
            ? s.t('monthly')
            : s.t('yearly');
        showPremiumToast(
          context,
          s
              .t('paymentCheckoutAmountMismatch')
              .replaceAll('{expected}', formatEgpPrice(expectedAmount))
              .replaceAll('{actual}', formatEgpPrice(result.amount))
              .replaceAll('{billing}', billingLabel)
              .replaceAll('{currency}', s.t('currencyEgp').trim()),
        );
        return;
      }

      if (result.subscriptionActivated) {
        _clearVoucher();
        await ref.read(authControllerProvider.notifier).refreshUser();
        ref.invalidate(subscriptionPageDataProvider);
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PaymentResultScreen(
              initialPhase: PaymentResultPhase.success,
              message: s.t('paymentResultSuccessPro'),
              orderId: result.orderId,
            ),
          ),
        );
        return;
      }

      if (!isValidProCheckoutResult(result)) {
        showPremiumToast(context, s.t('paymentCheckoutInvalidResponse'));
        return;
      }

      final checkoutUrl = result.redirectUrl!.trim();

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentCheckoutScreen(
            checkoutUrl: checkoutUrl,
            orderId: result.orderId,
          ),
        ),
      );

      if (mounted) {
        // Returning from the external checkout can mean the plan changed, so
        // reload the user too — feature gates read capabilities from it.
        try {
          await ref.read(authControllerProvider.notifier).refreshUser();
        } catch (_) {}
        if (mounted) ref.invalidate(subscriptionPageDataProvider);
      }
    } catch (e) {
      if (mounted) {
        showPremiumToast(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _payLoading = false);
    }
  }

  Future<void> _buyExtraMenus() async {
    if (_extraMenusLoading) return;
    final s = AppStrings(ref.read(localeProvider));
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    if (!context.mounted) return;
    final gateOk = await showPhoneVerificationForPayment(context, ref);
    if (!gateOk || !mounted) return;

    final freshUser = ref.read(authControllerProvider).user;
    if (freshUser == null) return;

    final name = freshUser.name.trim();
    final phone = formatPhoneForPaymentGateway(
      freshUser.phoneNumber?.trim() ?? '',
    );
    if (name.isEmpty || phone.isEmpty) {
      if (!mounted) return;
      showPremiumToast(context, s.t('payProError'));
      return;
    }

    setState(() => _extraMenusLoading = true);
    try {
      final result = await ref
          .read(paymentRepositoryProvider)
          .purchaseExtraMenus(
            quantity: _extraMenusQuantity,
            name: name,
            mobile: phone,
            email: paymentEmailForGateway(
              email: freshUser.email,
              userId: freshUser.id,
              phone: freshUser.phoneNumber,
            ),
          );
      if (!mounted) return;

      if (!isValidExtraMenusCheckoutResult(result)) {
        showPremiumToast(context, s.t('paymentCheckoutInvalidResponse'));
        return;
      }

      final checkoutUrl = result.redirectUrl!.trim();

      // Clear purchase loading before opening checkout (web parity).
      setState(() => _extraMenusLoading = false);

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PaymentCheckoutScreen(
            checkoutUrl: checkoutUrl,
            orderId: result.orderId,
          ),
        ),
      );

      if (mounted) {
        await ref.read(authControllerProvider.notifier).refreshUser();
        ref.invalidate(subscriptionPageDataProvider);
      }
    } catch (e) {
      if (mounted) showPremiumToast(context, e.toString());
    } finally {
      if (mounted && _extraMenusLoading) {
        setState(() => _extraMenusLoading = false);
      }
    }
  }

  Future<void> _downgradeToFree() async {
    if (_downgradeLoading) return;
    final s = AppStrings(ref.read(localeProvider));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('downgradeToFreeTitle')),
        content: Text(s.t('downgradeToFreeConfirmMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.t('downgradeToFreeAction')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _downgradeLoading = true);
    try {
      await ref.read(subscriptionRepositoryProvider).downgradeToFree();
      if (!mounted) return;
      await ref.read(authControllerProvider.notifier).refreshUser();
      ref.invalidate(subscriptionPageDataProvider);
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('downgradeToFreeSuccess'));
    } catch (e) {
      if (mounted) EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _downgradeLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          fallbackRoute: '/menus/${widget.menuId}/more',
          title: const SizedBox.shrink(),
          actions: const [
            Padding(
              padding: EdgeInsetsDirectional.only(end: SubSpacing.xs),
              child: LocaleToggle(compact: true),
            ),
          ],
        ),
        body: pageAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(subscriptionPageDataProvider),
            retryLabel: s.t('retry'),
          ),
          data: (data) {
            final subscription = data.subscription;
            final currentPlanName =
                subscription?.resolvedPlanName ??
                ref.read(authControllerProvider).user?.subscription?.planName ??
                '';
            final currentPlanKey = currentPlanName.toLowerCase().trim();
            final isCurrentPro = currentPlanKey == 'pro';
            final canUpgrade = !isCurrentPro;
            final isFreeUser = isFreePlanFromDetails(
              planId:
                  subscription?.planId ??
                  ref.read(authControllerProvider).user?.subscription?.planId,
              planName: currentPlanName,
            );
            final voucherBillingKey =
                _billingChoiceForVoucher(
                      isProUser: isCurrentPro,
                      canUpgradeToPro: canUpgrade,
                      subscription: subscription,
                    ) ==
                    ProBillingChoice.monthly
                ? 'monthly'
                : 'yearly';

            final proMatches = data.plans
                .where((p) => p.nameKey == 'pro')
                .toList();
            final pro = proMatches.isEmpty ? null : proMatches.first;
            final pricing = ResolvedProPricing.fromPlan(
              pro,
              canUpgrade: canUpgrade,
              applyIntroOffers: isFreeUser,
            );

            final rows = buildPricingComparisonRows(s);
            final comparisonRows = buildMobileComparisonRows(s);
            final highlights = conversionHighlightRows(rows);

            final voucherDiscounted = canUpgrade && _hasDiscountVoucher
                ? _voucherValidation?.discountedPrice?.toDouble()
                : null;
            final voucherOriginal = canUpgrade && _hasDiscountVoucher
                ? _voucherValidation?.originalPrice?.toDouble()
                : null;
            final proUpgradeEnabled = canUpgrade && !_hasDurationVoucher;

            return Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(subscriptionPageDataProvider);
                      await ref.read(subscriptionPageDataProvider.future);
                    },
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: shellTabContentPadding(context).copyWith(
                              top: SubSpacing.xs,
                              bottom: proUpgradeEnabled ? 100 : SubSpacing.lg,
                            ),
                            child: ResponsiveContent(
                              maxWidth: formContentMaxWidth(context),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PricingScreenHeader(s: s),
                                  const SizedBox(height: SubSpacing.sm),
                                  CompactCurrentPlanChip(
                                    planName: currentPlanName,
                                    status: subscription?.status,
                                    s: s,
                                  ),
                                  if (isCurrentPro) ...[
                                    const SizedBox(height: SubSpacing.sm),
                                    SubscriptionProgressCard(
                                      s: s,
                                      locale: locale,
                                      subscription: subscription,
                                    ),
                                    const SizedBox(height: SubSpacing.md),
                                    SubscriptionExtraMenusCard(
                                      s: s,
                                      // Authoritative display price:
                                      // GET /owner/user/subscription (not /auth/me).
                                      unitPrice: resolveExtraMenuUnitPrice(
                                        subscription?.extraMenuPrice,
                                      ),
                                      currentExtraMenus:
                                          subscription?.extraMenus ??
                                          ref
                                              .watch(authControllerProvider)
                                              .user
                                              ?.subscription
                                              ?.extraMenus ??
                                          0,
                                      quantity: _extraMenusQuantity,
                                      onQuantityChanged: (q) => setState(
                                        () => _extraMenusQuantity = q,
                                      ),
                                      onBuy: _buyExtraMenus,
                                      isLoading: _extraMenusLoading,
                                    ),
                                  ],
                                  const SizedBox(height: SubSpacing.sm),
                                  SubscriptionVoucherSection(
                                    s: s,
                                    billingCycle: voucherBillingKey,
                                    isProUser: isCurrentPro,
                                    canUpgradeToPro: canUpgrade,
                                    appliedCode: _appliedVoucherCode,
                                    validation: _voucherValidation,
                                    checking: _voucherChecking,
                                    redeemLoading: _voucherRedeemLoading,
                                    disabled: _payLoading,
                                    onApply: (code) => _applyVoucher(
                                      code,
                                      isProUser: isCurrentPro,
                                      canUpgradeToPro: canUpgrade,
                                      subscription: subscription,
                                    ),
                                    onClear: _clearVoucher,
                                    onRedeemDuration: _redeemDurationVoucher,
                                  ),
                                  const SizedBox(height: SubSpacing.sm),
                                  PricingProConversionCard(
                                    s: s,
                                    pricing: pricing,
                                    highlightRows: highlights,
                                    proBillingChoice: _proBillingChoice,
                                    onProBillingChange: _onBillingChange,
                                    isCurrentPro: isCurrentPro,
                                    canUpgrade: canUpgrade,
                                    featuresExpanded: _featuresExpanded,
                                    voucherDiscountedPrice: voucherDiscounted,
                                    voucherOriginalPrice: voucherOriginal,
                                    onViewAllFeatures: () {
                                      setState(
                                        () => _featuresExpanded =
                                            !_featuresExpanded,
                                      );
                                    },
                                  ),
                                  if (_featuresExpanded) ...[
                                    const SizedBox(height: SubSpacing.md),
                                    PricingComparisonTable(
                                      s: s,
                                      rows: comparisonRows,
                                      currentPlanKey: currentPlanKey,
                                    ),
                                    const SizedBox(height: SubSpacing.md),
                                    PricingCustomPlanCard(s: s),
                                  ],
                                  if (isCurrentPro) ...[
                                    const SizedBox(height: SubSpacing.md),
                                    SubscriptionDowngradeCard(
                                      s: s,
                                      onDowngrade: _downgradeToFree,
                                      isLoading: _downgradeLoading,
                                    ),
                                  ],
                                  const SizedBox(height: SubSpacing.sm),
                                  Text(
                                    s.t('paymentNote'),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.textSubtle,
                                          height: 1.35,
                                          fontSize: 11,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (proUpgradeEnabled)
                  _StickyUpgradeBar(
                    s: s,
                    introHint: pricing.showIntroFor(_proBillingChoice)
                        ? (_proBillingChoice == ProBillingChoice.monthly
                              ? s.t('pricingStickyCtaHint')
                              : s.t('pricingStickyCtaHintYearly'))
                        : null,
                    onUpgrade: () => _startProUpgrade(pricing: pricing),
                    isLoading: _payLoading,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StickyUpgradeBar extends StatelessWidget {
  const _StickyUpgradeBar({
    required this.s,
    required this.introHint,
    required this.onUpgrade,
    required this.isLoading,
  });

  final AppStrings s;
  final String? introHint;
  final VoidCallback onUpgrade;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            responsiveHorizontalPadding(context),
            10,
            responsiveHorizontalPadding(context),
            10,
          ),
          child: ResponsiveContent(
            maxWidth: formContentMaxWidth(context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (introHint != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      introHint!,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.accentPurple,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                SubscriptionCompactCta(
                  label: s.t('pricingUpgradeNow'),
                  onPressed: isLoading ? null : onUpgrade,
                  isLoading: isLoading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.retryLabel,
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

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
