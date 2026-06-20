import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../data/import_confirm_summary.dart';
import '../data/menu_import_repository.dart';

enum ImportConfirmAction {
  cancelled,
  reviewFirst,
  reviewProblems,
  reviewDuplicates,
  skipDuplicates,
  addDespiteDuplicates,
  confirmed,
}

class ImportConfirmDialogResult {
  const ImportConfirmDialogResult({
    required this.action,
    this.acknowledgedIncomplete = false,
    this.duplicateChoice,
  });

  final ImportConfirmAction action;
  final bool acknowledgedIncomplete;
  final ImportDuplicateResolution? duplicateChoice;
}

class ImportConfirmDialog extends StatefulWidget {
  const ImportConfirmDialog({
    super.key,
    required this.summary,
    required this.locale,
  });

  final ImportConfirmSummary summary;
  final String locale;

  static Future<ImportConfirmDialogResult?> show(
    BuildContext context, {
    required ImportConfirmSummary summary,
    required String locale,
  }) {
    return showDialog<ImportConfirmDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ImportConfirmDialog(
        summary: summary,
        locale: locale,
      ),
    );
  }

  @override
  State<ImportConfirmDialog> createState() => _ImportConfirmDialogState();
}

class _ImportConfirmDialogState extends State<ImportConfirmDialog> {
  bool _ackIncomplete = false;
  ImportDuplicateResolution? _duplicateChoice;

  AppStrings get s => AppStrings(widget.locale);
  ImportConfirmSummary get summary => widget.summary;

  Color get _accentColor => switch (summary.quality) {
        ImportConfirmQuality.clean => const Color(0xFF10B981),
        ImportConfirmQuality.duplicates => const Color(0xFFD97706),
        ImportConfirmQuality.mixedCurrency => const Color(0xFFD97706),
        ImportConfirmQuality.problems => AppColors.error,
      };

  IconData get _headerIcon => switch (summary.quality) {
        ImportConfirmQuality.clean => Icons.check_circle_outline_rounded,
        ImportConfirmQuality.duplicates => Icons.content_copy_rounded,
        ImportConfirmQuality.mixedCurrency => Icons.payments_outlined,
        ImportConfirmQuality.problems => Icons.error_outline_rounded,
      };

  bool get _needsDuplicateChoice =>
      summary.duplicates.any((d) => d.status == 'exact_duplicate');

  bool get _canConfirm {
    if (summary.itemsToAdd == 0) return false;
    if (summary.hasCriticalIssues && !_ackIncomplete) return false;
    if (summary.hasDuplicateChoices &&
        _needsDuplicateChoice &&
        _duplicateChoice == null) {
      return false;
    }
    if (summary.problemItemCount > 0 && !_ackIncomplete) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = widget.locale == 'ar';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Header(
              title: s.t('importConfirmTitle'),
              icon: _headerIcon,
              color: _accentColor,
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SummaryGrid(summary: summary, s: s),
                    const SizedBox(height: 10),
                    _InfoRow(
                      icon: Icons.restaurant_menu_rounded,
                      label: s.t('importTargetMenu'),
                      value: summary.menuName,
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      icon: Icons.payments_outlined,
                      label: s.t('importCurrency'),
                      value: summary.currencyLabel,
                      warning: summary.currencyWarning,
                    ),
                    if (summary.hasDuplicateChoices) ...[
                      const SizedBox(height: 12),
                      _WarningBanner(
                        color: const Color(0xFFFFFBEB),
                        borderColor: const Color(0xFFFDE68A),
                        iconColor: const Color(0xFFB45309),
                        icon: Icons.content_copy_rounded,
                        message: s.t('importDupFoundMessage'),
                      ),
                      const SizedBox(height: 8),
                      ...summary.duplicates.take(3).map(
                            (d) => _DuplicateRow(detail: d, s: s, isRtl: isRtl),
                          ),
                      if (summary.duplicates.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            s.t('importDupMore')
                                .replaceAll('{n}', '${summary.duplicates.length - 3}'),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSubtle,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () => Navigator.pop(
                              context,
                              const ImportConfirmDialogResult(
                                action: ImportConfirmAction.reviewDuplicates,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                            child: Text(
                              s.t('importDupReview'),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                          _ChoiceChip(
                            label: s.t('importDupAddAnyway'),
                            selected:
                                _duplicateChoice == ImportDuplicateResolution.keep,
                            onTap: () => setState(
                              () => _duplicateChoice =
                                  ImportDuplicateResolution.keep,
                            ),
                          ),
                          _ChoiceChip(
                            label: s.t('importDupSkip'),
                            selected:
                                _duplicateChoice == ImportDuplicateResolution.skip,
                            onTap: () => setState(
                              () => _duplicateChoice =
                                  ImportDuplicateResolution.skip,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (summary.problemItemCount > 0) ...[
                      const SizedBox(height: 12),
                      _WarningBanner(
                        color: const Color(0xFFFEF2F2),
                        borderColor: const Color(0xFFFECACA),
                        iconColor: AppColors.error,
                        icon: Icons.warning_amber_rounded,
                        message: s.t('importProblemsWarning'),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => Navigator.pop(
                            context,
                            const ImportConfirmDialogResult(
                              action: ImportConfirmAction.reviewProblems,
                            ),
                          ),
                          icon: const Icon(Icons.search_rounded, size: 16),
                          label: Text(
                            s.t('importReviewProblems'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                    if ((summary.hasCriticalIssues ||
                            summary.problemItemCount > 0) &&
                        summary.itemsToAdd > 0) ...[
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _ackIncomplete,
                        onChanged: (v) =>
                            setState(() => _ackIncomplete = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          s.t('importAckIncomplete'),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: _canConfirm
                        ? () => Navigator.pop(
                              context,
                              ImportConfirmDialogResult(
                                action: ImportConfirmAction.confirmed,
                                acknowledgedIncomplete: _ackIncomplete,
                                duplicateChoice: _duplicateChoice,
                              ),
                            )
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: _canConfirm
                          ? (summary.quality == ImportConfirmQuality.clean
                              ? const Color(0xFF10B981)
                              : AppColors.accentPurple)
                          : null,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(s.t('importConfirmImport')),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(
                            context,
                            const ImportConfirmDialogResult(
                              action: ImportConfirmAction.reviewFirst,
                            ),
                          ),
                          child: Text(
                            s.t('importReviewFirst'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(
                            context,
                            const ImportConfirmDialogResult(
                              action: ImportConfirmAction.cancelled,
                            ),
                          ),
                          child: Text(s.t('cancel')),
                        ),
                      ),
                    ],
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

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary, required this.s});

  final ImportConfirmSummary summary;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (summary.categoriesMatched > 0)
          _StatChip(
            label: s.t('importConfirmCatsMatched'),
            value: '${summary.categoriesMatched}',
            tone: _ChipTone.neutral,
          ),
        _StatChip(
          label: s.t('importConfirmCats'),
          value: '${summary.categoriesToAdd}',
          tone: _ChipTone.positive,
        ),
        _StatChip(
          label: s.t('importConfirmItems'),
          value: '${summary.itemsToAdd}',
          tone: _ChipTone.positive,
        ),
        if (summary.itemsSkipped > 0)
          _StatChip(
            label: s.t('importConfirmSkipped'),
            value: '${summary.itemsSkipped}',
            tone: _ChipTone.neutral,
          ),
        if (summary.duplicateCount > 0)
          _StatChip(
            label: s.t('importDuplicates'),
            value: '${summary.duplicateCount}',
            tone: _ChipTone.warning,
          ),
        if (summary.problemItemCount > 0)
          _StatChip(
            label: s.t('importConfirmProblems'),
            value: '${summary.problemItemCount}',
            tone: _ChipTone.danger,
          ),
      ],
    );
  }
}

enum _ChipTone { positive, warning, danger, neutral }

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final _ChipTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = switch (tone) {
      _ChipTone.positive => (
          const Color(0xFFECFDF5),
          const Color(0xFF059669),
          const Color(0xFFA7F3D0),
        ),
      _ChipTone.warning => (
          const Color(0xFFFFFBEB),
          const Color(0xFFB45309),
          const Color(0xFFFDE68A),
        ),
      _ChipTone.danger => (
          const Color(0xFFFEF2F2),
          AppColors.error,
          const Color(0xFFFECACA),
        ),
      _ChipTone.neutral => (
          AppColors.pageBackground,
          AppColors.textSecondary,
          AppColors.border,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.$3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: colors.$2,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 9, color: colors.$2, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.warning = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: warning ? const Color(0xFFB45309) : AppColors.textSubtle,
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 11, color: AppColors.textSubtle),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: warning ? const Color(0xFFB45309) : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.color,
    required this.borderColor,
    required this.iconColor,
    required this.icon,
    required this.message,
  });

  final Color color;
  final Color borderColor;
  final Color iconColor;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 11, color: iconColor, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _DuplicateRow extends StatelessWidget {
  const _DuplicateRow({
    required this.detail,
    required this.s,
    required this.isRtl,
  });

  final ImportDuplicateDetail detail;
  final AppStrings s;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    final catName = detail.existingCategoryName;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.fiber_manual_record, size: 6, color: AppColors.textSubtle),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.itemLabel.isEmpty ? '—' : detail.itemLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (catName != null && catName.isNotEmpty)
                  Text(
                    s.t('importDupUnderCategory')
                        .replaceAll('{category}', catName),
                    style: const TextStyle(
                      fontSize: 10,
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

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: VisualDensity.compact,
      selectedColor: AppColors.accentPurple.withValues(alpha: 0.15),
    );
  }
}
