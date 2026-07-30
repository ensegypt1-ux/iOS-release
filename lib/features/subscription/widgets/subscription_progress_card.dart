import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../models/subscription_details.dart';
import 'subscription_ui_tokens.dart';

/// Computed Pro period progress from [SubscriptionDetails] start/end dates.
class SubscriptionPeriodProgress {
  const SubscriptionPeriodProgress({
    required this.startDate,
    required this.endDate,
    required this.remainingDays,
    required this.remainingFraction,
    required this.isExpired,
  });

  final DateTime startDate;
  final DateTime endDate;

  /// Whole days left (ceil of remaining duration); 0 when expired.
  final int remainingDays;

  /// Fraction of the billing period still remaining (0–1).
  final double remainingFraction;

  final bool isExpired;

  static SubscriptionPeriodProgress? tryCompute(SubscriptionDetails? details) {
    final start = details?.startDate;
    final end = details?.endDate;
    if (start == null || end == null) return null;
    if (!end.isAfter(start)) return null;

    final now = DateTime.now();
    final totalMs = end.difference(start).inMilliseconds;
    if (totalMs <= 0) return null;

    final remainingMs = end.difference(now).inMilliseconds;
    final isExpired = remainingMs <= 0;
    final remainingFraction = isExpired
        ? 0.0
        : (remainingMs / totalMs).clamp(0.0, 1.0);

    final remainingDays = isExpired
        ? 0
        : (remainingMs / Duration.millisecondsPerDay).ceil().clamp(0, 99999);

    return SubscriptionPeriodProgress(
      startDate: start,
      endDate: end,
      remainingDays: remainingDays,
      remainingFraction: remainingFraction,
      isExpired: isExpired,
    );
  }
}

/// Purple progress card for the active Pro subscription period.
class SubscriptionProgressCard extends StatelessWidget {
  const SubscriptionProgressCard({
    super.key,
    required this.s,
    required this.locale,
    this.subscription,
  });

  final AppStrings s;
  final String locale;
  final SubscriptionDetails? subscription;

  @override
  Widget build(BuildContext context) {
    final progress = SubscriptionPeriodProgress.tryCompute(subscription);
    if (progress == null) {
      return _EmptyProgressCard(s: s);
    }
    return _FilledProgressCard(
      s: s,
      locale: locale,
      progress: progress,
    );
  }
}

class _EmptyProgressCard extends StatelessWidget {
  const _EmptyProgressCard({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SubSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(SubRadii.card),
        border: Border.all(color: AppColors.border),
        boxShadow: SubShadows.card(context),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.hourglass_empty_rounded,
              size: 22,
              color: AppColors.textSubtle,
            ),
          ),
          const SizedBox(width: SubSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('subscriptionProgressUnavailableTitle'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.t('subscriptionProgressUnavailableMessage'),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilledProgressCard extends StatelessWidget {
  const _FilledProgressCard({
    required this.s,
    required this.locale,
    required this.progress,
  });

  final AppStrings s;
  final String locale;
  final SubscriptionPeriodProgress progress;

  String _formatDate(DateTime date) {
    return DateFormat.yMMMd(locale == 'ar' ? 'ar' : 'en').format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final pct = (progress.remainingFraction * 100).round().clamp(0, 100);
    final remainingLabel = progress.isExpired
        ? s.t('subscriptionProgressExpired')
        : s
            .t('subscriptionProgressRemainingDays')
            .replaceAll('{days}', '${progress.remainingDays}');

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SubRadii.card + 2),
        border: Border.all(
          color: AppColors.accentPurple.withValues(alpha: 0.28),
          width: 1.5,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accentPurple.withValues(alpha: 0.12),
            AppColors.primary.withValues(alpha: 0.06),
            Colors.white,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accentPurple.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.accentPurple,
                        AppColors.primaryDark,
                      ],
                    ),
                    boxShadow: SubShadows.cta(context),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: SubSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('subscriptionProgressTitle'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        remainingLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: progress.isExpired
                              ? AppColors.error
                              : AppColors.accentPurple,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(SubRadii.chip),
                    border: Border.all(
                      color: AppColors.accentPurple.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    s
                        .t('subscriptionProgressPercent')
                        .replaceAll('{percent}', '$pct'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentPurple,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SubSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(SubRadii.pill),
              child: SizedBox(
                height: 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: AppColors.accentPurple.withValues(alpha: 0.12),
                    ),
                    FractionallySizedBox(
                      widthFactor: progress.remainingFraction.clamp(0.0, 1.0),
                      alignment: AlignmentDirectional.centerStart,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(SubRadii.pill),
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.glowPurple,
                              AppColors.accentPurple,
                              AppColors.primaryDark,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: SubSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _DateStat(
                    label: s.t('subscriptionProgressStart'),
                    value: _formatDate(progress.startDate),
                    icon: Icons.play_circle_outline_rounded,
                  ),
                ),
                const SizedBox(width: SubSpacing.xs),
                Expanded(
                  child: _DateStat(
                    label: s.t('subscriptionProgressExpiry'),
                    value: _formatDate(progress.endDate),
                    icon: Icons.event_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateStat extends StatelessWidget {
  const _DateStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(SubRadii.chip),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
