import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import 'subscription_ui_tokens.dart';

/// Centered page header — subtitle wraps on small screens (not clipped in AppBar).
class PricingScreenHeader extends StatelessWidget {
  const PricingScreenHeader({super.key, required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SubSpacing.xs),
      child: Column(
        children: [
          Text(
            s.t('subscriptionPageTitle'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: AppColors.textPrimary,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            s.t('subscriptionPageDescription'),
            textAlign: TextAlign.center,
            maxLines: 3,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}
