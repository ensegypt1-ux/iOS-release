import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/menu/work_hours.dart';
import '../../../theme/app_theme.dart';

class WorkingHoursEditor extends StatelessWidget {
  const WorkingHoursEditor({
    super.key,
    required this.locale,
    required this.hours,
    required this.onChanged,
  });

  final String locale;
  final WorkHours hours;
  final ValueChanged<WorkHours> onChanged;

  String _dayLabel(AppStrings s, String day) => s.t('businessHoursDay_$day');

  void _updateDay(String day, DaySchedule schedule) {
    onChanged({...hours, day: schedule});
  }

  Future<void> _pickTime(
    BuildContext context,
    String day,
    String field,
    String current,
  ) async {
    final initial =
        timeStringToTimeOfDay(current) ?? const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) return;
    final row = hours[day]!;
    final value = timeOfDayToTimeString(picked);
    _updateDay(
      day,
      field == 'open' ? row.copyWith(open: value) : row.copyWith(close: value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in kWorkDayKeys) ...[
          _DayRow(
            dayLabel: _dayLabel(s, day),
            schedule: hours[day]!,
            toLabel: s.t('businessHoursTo'),
            closedLabel: s.t('businessHoursClosed'),
            onOpenTap: () => _pickTime(context, day, 'open', hours[day]!.open),
            onCloseTap: () =>
                _pickTime(context, day, 'close', hours[day]!.close),
            onClosedChanged: (closed) =>
                _updateDay(day, hours[day]!.copyWith(closed: closed)),
          ),
          if (day != kWorkDayKeys.last) const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.md),
        _InfoNote(text: s.t('businessHoursNote')),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.dayLabel,
    required this.schedule,
    required this.toLabel,
    required this.closedLabel,
    required this.onOpenTap,
    required this.onCloseTap,
    required this.onClosedChanged,
  });

  final String dayLabel;
  final DaySchedule schedule;
  final String toLabel;
  final String closedLabel;
  final VoidCallback onOpenTap;
  final VoidCallback onCloseTap;
  final ValueChanged<bool> onClosedChanged;

  @override
  Widget build(BuildContext context) {
    final isClosed = schedule.closed;
    final opacity = isClosed ? 0.75 : 1.0;

    return Opacity(
      opacity: opacity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  dayLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                ),
              ),
              Checkbox(
                value: isClosed,
                onChanged: (value) => onClosedChanged(value ?? false),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              Flexible(
                child: Text(
                  closedLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _TimeField(
                  value: formatTimeDisplay(schedule.open),
                  enabled: !isClosed,
                  onTap: isClosed ? null : onOpenTap,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  toLabel,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
              Expanded(
                child: _TimeField(
                  value: formatTimeDisplay(schedule.close),
                  enabled: !isClosed,
                  onTap: isClosed ? null : onCloseTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.value,
    required this.enabled,
    this.onTap,
  });

  final String value;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled
          ? AppColors.pageBackground
          : AppColors.pageBackground.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.textPrimary.withValues(alpha: 0.08),
            ),
          ),
          alignment: Alignment.center,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color:
                        enabled ? AppColors.textPrimary : AppColors.textSubtle,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Color(0xFF2563EB),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: const Color(0xFF1E40AF),
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
