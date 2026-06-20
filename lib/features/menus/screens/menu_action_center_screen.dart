import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/routing/navigation_helpers.dart';
import '../../../shared/widgets/nested_screen_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../menu_health/menu_health_models.dart';
import '../menu_health/menu_health_provider.dart';
import '../menu_health/menu_owner_refresh.dart';

class MenuActionCenterScreen extends ConsumerStatefulWidget {
  const MenuActionCenterScreen({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuActionCenterScreen> createState() =>
      _MenuActionCenterScreenState();
}

class _MenuActionCenterScreenState extends ConsumerState<MenuActionCenterScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      refreshMenuOwnerData(ref, widget.menuId);
    });
  }

  String _severityLabel(AppStrings s, MenuHealthSeverity severity) {
    return switch (severity) {
      MenuHealthSeverity.critical => s.t('menuHealthSeverityCritical'),
      MenuHealthSeverity.important => s.t('menuHealthSeverityImportant'),
      MenuHealthSeverity.suggestion => s.t('menuHealthSeveritySuggestion'),
    };
  }

  Color _severityColor(MenuHealthSeverity severity) {
    return switch (severity) {
      MenuHealthSeverity.critical => const Color(0xFFDC2626),
      MenuHealthSeverity.important => const Color(0xFFD97706),
      MenuHealthSeverity.suggestion => const Color(0xFF2563EB),
    };
  }

  Future<void> _snooze(
    WidgetRef ref,
    MenuHealthAction action,
  ) async {
    final storage = await ref.read(menuHealthStorageProvider.future);
    await storage.snooze(widget.menuId, action.id);
    ref.read(menuHealthRefreshProvider.notifier).bump();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final healthAsync = ref.watch(menuHealthProvider(widget.menuId));

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      appBar: NestedScreenAppBar(
        fallbackRoute: '/menus/${widget.menuId}',
        title: Text(s.t('menuHealthActionCenterTitle')),
      ),
      body: healthAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (snapshot) {
          if (snapshot.actions.isEmpty) {
            return _AllGoodState(s: s);
          }

          final sorted = [...snapshot.actions]
            ..sort((a, b) {
              final sev = a.severity.sortOrder.compareTo(b.severity.sortOrder);
              if (sev != 0) return sev;
              return a.id.compareTo(b.id);
            });

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                s.t('menuHealthActionCenterSubtitle'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < sorted.length; i++) ...[
                _ActionCard(
                  key: ValueKey(sorted[i].id),
                  action: sorted[i],
                  title: s.t(sorted[i].titleKey),
                  reason: s.t(sorted[i].reasonKey),
                  severityLabel: _severityLabel(s, sorted[i].severity),
                  severityColor: _severityColor(sorted[i].severity),
                  fixLabel: s.t('menuHealthFixNow'),
                  remindLabel: s.t('menuHealthRemindLater'),
                  fixRoute: sorted[i].route,
                  onSnooze: sorted[i].snoozable
                      ? () => _snooze(ref, sorted[i])
                      : null,
                  entranceDelayMs: 40 * i,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          );
        },
      ),
    );
  }
}

class _AllGoodState extends StatelessWidget {
  const _AllGoodState({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFD1FAE5),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: Color(0xFF059669),
                size: 32,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              s.t('menuHealthAllGood'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              s.t('menuHealthAllGoodHint'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatefulWidget {
  const _ActionCard({
    super.key,
    required this.action,
    required this.title,
    required this.reason,
    required this.severityLabel,
    required this.severityColor,
    required this.fixLabel,
    required this.remindLabel,
    required this.fixRoute,
    this.onSnooze,
    this.entranceDelayMs = 0,
  });

  final MenuHealthAction action;
  final String title;
  final String reason;
  final String severityLabel;
  final Color severityColor;
  final String fixLabel;
  final String remindLabel;
  final String fixRoute;
  final VoidCallback? onSnooze;
  final int entranceDelayMs;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _fixInProgress = false;

  Future<void> _handleFix() async {
    if (_fixInProgress) return;
    setState(() => _fixInProgress = true);
    try {
      await navigateHealthFixRoute(context, widget.fixRoute);
    } finally {
      if (mounted) setState(() => _fixInProgress = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + widget.entranceDelayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 8),
            child: child,
          ),
        );
      },
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.textPrimary.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 3),
            spreadRadius: -4,
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.severityColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.severityLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: widget.severityColor,
                  ),
                ),
              ),
              if (widget.action.count != null) ...[
                const Spacer(),
                Text(
                  '${widget.action.count}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.reason,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _fixInProgress ? null : _handleFix,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accentPurple,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _fixInProgress
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.fixLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              if (widget.onSnooze != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: _fixInProgress ? null : widget.onSnooze,
                  child: Text(
                    widget.remindLabel,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
    );
  }
}
