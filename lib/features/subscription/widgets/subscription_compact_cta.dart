import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import 'subscription_ui_tokens.dart';

class SubscriptionCompactCta extends StatelessWidget {
  const SubscriptionCompactCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SubRadii.chip),
        gradient: onPressed == null && !isLoading
            ? null
            : AppGradients.primaryButton,
        color: onPressed == null && !isLoading
            ? AppColors.border
            : null,
        boxShadow: onPressed == null && !isLoading
            ? null
            : SubShadows.cta(context),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onPressed,
          borderRadius: BorderRadius.circular(SubRadii.chip),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SubSpacing.md,
              vertical: 11,
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class SubscriptionCurrentBadge extends StatelessWidget {
  const SubscriptionCurrentBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SubRadii.chip),
        color: theme.colorScheme.primary.withValues(alpha: 0.06),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_rounded,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: SubSpacing.xxs),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
