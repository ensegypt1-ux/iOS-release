import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.success = false,
    this.loadingLabel,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool success;
  final String? loadingLabel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isBusy = loading || success;
    final disabled = onPressed == null || isBusy;
    final minHeight = compact ? 36.0 : 44.0;
    final showLoadingLabel =
        loading && !success && (loadingLabel?.isNotEmpty ?? false);
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: compact ? 14 : 15,
      fontWeight: FontWeight.w700,
      color: disabled && !success && !loading
          ? AppColors.textSecondary
          : Colors.white,
      height: 1.25,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.button),
        gradient: !success && (loading || onPressed != null)
            ? AppGradients.primaryButton
            : null,
        color: success
            ? AppColors.success
            : (onPressed == null && !loading ? AppColors.border : null),
        boxShadow: disabled && !success ? null : AppShadows.primaryButton,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(AppRadii.button),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: compact ? 8 : 10,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: success
                  ? Row(
                      key: const ValueKey('success'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: labelStyle?.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    )
                  : loading
                  ? Row(
                      key: const ValueKey('loading'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        ),
                        if (showLoadingLabel) ...[
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              loadingLabel!,
                              textAlign: TextAlign.center,
                              softWrap: true,
                              style: labelStyle?.copyWith(
                                fontSize: compact ? 13 : 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : Text(
                      label,
                      key: const ValueKey('label'),
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: labelStyle,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 44,
        minWidth: double.infinity,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.button),
          color: AppColors.background.withValues(alpha: 0.85),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
          boxShadow: AppShadows.card,
        ),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            backgroundColor: Colors.transparent,
            side: BorderSide.none,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.button),
            ),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          child: Text(label, textAlign: TextAlign.center, softWrap: true),
        ),
      ),
    );
  }
}
