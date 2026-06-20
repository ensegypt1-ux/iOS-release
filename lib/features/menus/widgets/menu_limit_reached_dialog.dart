import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/subscription/subscription_gate.dart';
import '../../../shared/models/auth_user.dart';
import '../../../theme/app_theme.dart';

/// Mirrors web dashboard `LimitReachedModal` when creating menus at plan quota.
class MenuLimitReachedDialog extends StatelessWidget {
  const MenuLimitReachedDialog({
    super.key,
    required this.locale,
    required this.subscription,
    required this.currentCount,
    required this.maxMenus,
    required this.onUpgrade,
  });

  final String locale;
  final SubscriptionInfo? subscription;
  final int currentCount;
  final int maxMenus;
  final VoidCallback onUpgrade;

  static Future<void> show(
    BuildContext context, {
    required String locale,
    required SubscriptionInfo? subscription,
    required int currentCount,
    required int maxMenus,
    required VoidCallback onUpgrade,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => MenuLimitReachedDialog(
        locale: locale,
        subscription: subscription,
        currentCount: currentCount,
        maxMenus: maxMenus,
        onUpgrade: onUpgrade,
      ),
    );
  }

  AppStrings get s => AppStrings(locale);

  String get _planName {
    final fromSub = subscription?.planName.trim();
    if (fromSub != null && fromSub.isNotEmpty) return fromSub;
    return ownerPlanDisplayName(subscription, s);
  }

  String get _description => s
      .t('limitReachedDescription')
      .replaceAll('{current}', '$currentCount')
      .replaceAll('{max}', '$maxMenus')
      .replaceAll('{plan}', _planName);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 32,
                  color: Colors.amber.shade600,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('limitReached'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                _description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t('currentPlan'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ),
                    Text(
                      '$_planName ($currentCount/$maxMenus)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(s.t('close')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onUpgrade();
                      },
                      icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                      label: Text(s.t('upgradePlan')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
