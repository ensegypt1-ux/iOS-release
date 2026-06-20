import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/env.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import 'subscription_ui_tokens.dart';

/// Standalone premium card for enterprise / custom plans — shown below the comparison table.
class PricingCustomPlanCard extends StatelessWidget {
  const PricingCustomPlanCard({super.key, required this.s});

  final AppStrings s;

  static const _featureKeys = [
    'pricingCustomPlanFeatureMenus',
    'pricingCustomPlanFeatureIntegrations',
    'pricingCustomPlanFeatureSupport',
    'pricingCustomPlanFeatureOnboarding',
    'pricingCustomPlanFeatureAdvanced',
  ];

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse(kWhatsAppSupportUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.royalPurple,
        border: Border.all(
          color: AppColors.borderStrong.withValues(alpha: 0.35),
        ),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    s.t('pricingCustomPlanBadge'),
                    style: const TextStyle(
                      color: Color(0xFFE9D5FF),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              s.t('pricingCustomPlanTitle'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.t('pricingCustomPlanSubtitle'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ..._featureKeys.map(
              (key) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: Color(0xFFA78BFA),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t(key),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  s.t('planCustomPrice'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(SubRadii.chip),
                color: const Color(0xFF25D366),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openWhatsApp,
                  borderRadius: BorderRadius.circular(SubRadii.chip),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.chat_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.t('pricingCustomPlanCta'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
