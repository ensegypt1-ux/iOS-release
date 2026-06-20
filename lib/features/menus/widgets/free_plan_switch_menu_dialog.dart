import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu.dart';
import '../../../theme/app_theme.dart';

/// Mirrors web dashboard `switchMenuTarget` modal when activating a menu at
/// the free-plan active menu limit.
class FreePlanSwitchMenuDialog extends StatefulWidget {
  const FreePlanSwitchMenuDialog({
    super.key,
    required this.targetMenu,
    required this.locale,
    required this.onConfirm,
    required this.onUpgrade,
  });

  final MenuModel targetMenu;
  final String locale;
  final Future<void> Function() onConfirm;
  final VoidCallback onUpgrade;

  static Future<void> show(
    BuildContext context, {
    required MenuModel targetMenu,
    required String locale,
    required Future<void> Function() onConfirm,
    required VoidCallback onUpgrade,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => FreePlanSwitchMenuDialog(
        targetMenu: targetMenu,
        locale: locale,
        onConfirm: onConfirm,
        onUpgrade: onUpgrade,
      ),
    );
  }

  @override
  State<FreePlanSwitchMenuDialog> createState() =>
      _FreePlanSwitchMenuDialogState();
}

class _FreePlanSwitchMenuDialogState extends State<FreePlanSwitchMenuDialog> {
  bool _isSwitching = false;

  AppStrings get s => AppStrings(widget.locale);

  Future<void> _handleConfirm() async {
    if (_isSwitching) return;
    setState(() => _isSwitching = true);
    try {
      await widget.onConfirm();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _isSwitching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final menuName = widget.targetMenu.localizedName(widget.locale);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.amber.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.amber.shade700,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.t('switchMenuLimitTitle'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSwitching
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: s.t('close'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                s.t('switchMenuLimitMessage'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.border.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('selectedMenu'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textSubtle,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menuName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: _isSwitching ? null : _handleConfirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentPurple,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSwitching
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                s.t('switching'),
                                style:
                                    const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          )
                        : Text(
                            s.t('switchMenuConfirm'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _isSwitching
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            widget.onUpgrade();
                          },
                    icon: const Icon(Icons.rocket_launch_outlined, size: 18),
                    label: Text(s.t('upgradePlan')),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed:
                        _isSwitching ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(s.t('cancel')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
