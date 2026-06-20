import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'app_button.dart';
import 'ensmenu_brand_ui.dart';
import 'ensmenu_logo.dart';

class EnsmenuLoadingScreen extends StatefulWidget {
  const EnsmenuLoadingScreen({
    super.key,
    this.message,
    this.compact = false,
    this.errorMessage,
    this.onRetry,
    this.retryLabel,
  });

  final String? message;
  final bool compact;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  State<EnsmenuLoadingScreen> createState() => _EnsmenuLoadingScreenState();
}

class _EnsmenuLoadingScreenState extends State<EnsmenuLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.compact ? 52.0 : 64.0;
    final hasError =
        widget.errorMessage != null && widget.errorMessage!.isNotEmpty;

    return EnsmenuBrandBackground(
      variant: EnsmenuBackgroundVariant.splash,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    QrPulseIndicator(
                      animation: _pulseController,
                      size: iconSize + 18,
                    ),
                    EnsmenuBrandIcon(size: iconSize * 0.88),
                  ],
                ),
                SizedBox(height: widget.compact ? 14 : 18),
                const EnsmenuLogo(
                  size: EnsmenuLogoSize.compact,
                  showIcon: false,
                ),
                if (hasError) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      widget.errorMessage!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                    ),
                  ),
                  if (widget.onRetry != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppPrimaryButton(
                      label: widget.retryLabel ?? 'Retry',
                      onPressed: widget.onRetry,
                      compact: true,
                    ),
                  ],
                ] else if (widget.message != null &&
                    widget.message!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    widget.message!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textSubtle,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QrPulseIndicator extends StatelessWidget {
  const QrPulseIndicator({
    super.key,
    required this.animation,
    this.size = 56,
  });

  final Animation<double> animation;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final scale = 1.0 + (0.08 * (1 - (2 * t - 1).abs()));
        final opacity = 0.18 + (0.12 * (1 - (2 * t - 1).abs()));
        return Transform.scale(
          scale: scale,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accentPurple.withValues(alpha: opacity),
            ),
          ),
        );
      },
    );
  }
}
