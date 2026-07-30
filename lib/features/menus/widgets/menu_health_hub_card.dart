import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../core/routing/navigation_helpers.dart';
import '../../../theme/app_theme.dart';
import '../menu_health/menu_health_models.dart';
import '../menu_health/menu_health_provider.dart';

class MenuHealthHubCard extends ConsumerStatefulWidget {
  const MenuHealthHubCard({super.key, required this.menuId});

  final int menuId;

  @override
  ConsumerState<MenuHealthHubCard> createState() => _MenuHealthHubCardState();
}

class _MenuHealthHubCardState extends ConsumerState<MenuHealthHubCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideIn;
  int? _lastOpenCount;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fadeIn = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _slideIn = Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: Curves.easeOutCubic,
          ),
        );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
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

  Color _accentForSnapshot(MenuHealthSnapshot snapshot) {
    if (snapshot.openCount == 0) return const Color(0xFF059669);
    final top = snapshot.topActions(limit: 1);
    if (top.isEmpty) return AppColors.accentPurple;
    return _severityColor(top.first.severity);
  }

  void _openActionCenter() {
    openActionCenter(context, widget.menuId);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);
    final healthAsync = ref.watch(menuHealthProvider(widget.menuId));

    return healthAsync.when(
      loading: () => FadeTransition(
        opacity: _fadeIn,
        child: SlideTransition(
          position: _slideIn,
          child: const _HealthCardSkeleton(),
        ),
      ),
      error: (error, stackTrace) => FadeTransition(
        opacity: _fadeIn,
        child: SlideTransition(
          position: _slideIn,
          child: Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.t('menuHealthTitle'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error.toString(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () =>
                          ref.invalidate(menuHealthProvider(widget.menuId)),
                      child: Text(s.t('retry')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      data: (snapshot) {
        _lastOpenCount ??= snapshot.openCount;
        final countKey = ValueKey<int>(snapshot.openCount);

        return FadeTransition(
          opacity: _fadeIn,
          child: SlideTransition(
            position: _slideIn,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                );
              },
              child: snapshot.openCount == 0
                  ? _HealthyCard(
                      key: const ValueKey('menu-health-all-good'),
                      title: s.t('menuHealthTitle'),
                      subtitle: s.t('menuHealthAllGood'),
                      hint: s.t('menuHealthAllGoodHint'),
                      onTap: _openActionCenter,
                    )
                  : _IssuesCard(
                      key: countKey,
                      snapshot: snapshot,
                      s: s,
                      accentColor: _accentForSnapshot(snapshot),
                      openCount: snapshot.openCount,
                      previousOpenCount: _lastOpenCount,
                      onOpenCountSettled: () {
                        _lastOpenCount = snapshot.openCount;
                      },
                      severityLabel: _severityLabel,
                      severityColor: _severityColor,
                      onTap: _openActionCenter,
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _IssuesCard extends StatefulWidget {
  const _IssuesCard({
    super.key,
    required this.snapshot,
    required this.s,
    required this.accentColor,
    required this.openCount,
    required this.previousOpenCount,
    required this.onOpenCountSettled,
    required this.severityLabel,
    required this.severityColor,
    required this.onTap,
  });

  final MenuHealthSnapshot snapshot;
  final AppStrings s;
  final Color accentColor;
  final int openCount;
  final int? previousOpenCount;
  final VoidCallback onOpenCountSettled;
  final String Function(AppStrings, MenuHealthSeverity) severityLabel;
  final Color Function(MenuHealthSeverity) severityColor;
  final VoidCallback onTap;

  @override
  State<_IssuesCard> createState() => _IssuesCardState();
}

class _IssuesCardState extends State<_IssuesCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onOpenCountSettled();
    });
  }

  @override
  void didUpdateWidget(covariant _IssuesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openCount != widget.openCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onOpenCountSettled();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = widget.snapshot.topActions(limit: 3);
    final openLabel = widget.s
        .t('menuHealthOpenCount')
        .replaceAll('{count}', '${widget.openCount}');

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  color: widget.accentColor.withValues(alpha: 0.85),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: widget.accentColor.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                Icons.task_alt_outlined,
                                size: 20,
                                color: widget.accentColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.s.t('menuHealthTitle'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.15,
                                        ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    widget.s.t('menuHealthSubtitle'),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                          height: 1.35,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            _AnimatedOpenCountBadge(
                              count: widget.openCount,
                              previousCount: widget.previousOpenCount,
                              label: openLabel,
                              accentColor: widget.accentColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        for (var i = 0; i < top.length; i++) ...[
                          _ActionPreviewRow(
                            title: widget.s.t(top[i].titleKey),
                            severityLabel: widget.severityLabel(
                              widget.s,
                              top[i].severity,
                            ),
                            severityColor: widget.severityColor(
                              top[i].severity,
                            ),
                            count: top[i].count,
                            index: i,
                          ),
                          if (i < top.length - 1) const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              widget.s.t('menuHealthViewAll'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accentPurple,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.accentPurple.withValues(
                                alpha: 0.9,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedOpenCountBadge extends StatelessWidget {
  const _AnimatedOpenCountBadge({
    required this.count,
    required this.previousCount,
    required this.label,
    required this.accentColor,
  });

  final int count;
  final int? previousCount;
  final String label;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final from = (previousCount ?? count).toDouble();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: from, end: count.toDouble()),
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accentColor.withValues(alpha: 0.18)),
          ),
          child: Text(
            label.replaceAll('{count}', '${value.round()}'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
        );
      },
    );
  }
}

class _ActionPreviewRow extends StatelessWidget {
  const _ActionPreviewRow({
    required this.title,
    required this.severityLabel,
    required this.severityColor,
    required this.index,
    this.count,
  });

  final String title;
  final String severityLabel;
  final Color severityColor;
  final int index;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index * 60)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 6),
            child: child,
          ),
        );
      },
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: severityColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              severityLabel,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: severityColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (count != null)
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _HealthyCard extends StatelessWidget {
  const _HealthyCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.hint,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF059669).withValues(alpha: 0.18),
            ),
            boxShadow: AppShadows.card,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  color: const Color(0xFF059669).withValues(alpha: 0.75),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD1FAE5),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 20,
                            color: Color(0xFF059669),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF059669),
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                hint,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                      height: 1.3,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSubtle,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthCardSkeleton extends StatelessWidget {
  const _HealthCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.border.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  width: 120,
                  decoration: BoxDecoration(
                    color: AppColors.border.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 11,
                  width: 180,
                  decoration: BoxDecoration(
                    color: AppColors.border.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 10,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.border.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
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
