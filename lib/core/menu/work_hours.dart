import 'package:flutter/material.dart';

/// Day keys in the same order as the web media settings page.
const List<String> kWorkDayKeys = [
  'sunday',
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
];

/// Matches web `timeStringToDate` validation: `^\d{2}:\d{2}$`
final RegExp kWorkHoursTimePattern = RegExp(r'^\d{2}:\d{2}$');

/// Per-day schedule — mirrors web `DaySchedule`.
class DaySchedule {
  const DaySchedule({
    this.open = '',
    this.close = '',
    this.closed = false,
  });

  final String open;
  final String close;
  final bool closed;

  DaySchedule copyWith({
    String? open,
    String? close,
    bool? closed,
  }) {
    return DaySchedule(
      open: open ?? this.open,
      close: close ?? this.close,
      closed: closed ?? this.closed,
    );
  }

  Map<String, dynamic> toJson() => {
        'open': open,
        'close': close,
        'closed': closed,
      };
}

typedef WorkHours = Map<String, DaySchedule>;

WorkHours initialWorkHours() {
  return {
    for (final day in kWorkDayKeys) day: const DaySchedule(),
  };
}

/// Port of web `normalizeWorkHours(raw)`.
WorkHours normalizeWorkHours(Map<String, dynamic>? raw) {
  final source = raw ?? const <String, dynamic>{};
  return {
    for (final day in kWorkDayKeys)
      day: () {
        final entry = source[day];
        if (entry is! Map) {
          return const DaySchedule();
        }
        return DaySchedule(
          open: entry['open'] is String ? entry['open'] as String : '',
          close: entry['close'] is String ? entry['close'] as String : '',
          closed: entry['closed'] == true,
        );
      }(),
  };
}

/// JSON payload shape sent with menu update — same as web `workingHours: workHours`.
Map<String, dynamic> workHoursToJson(WorkHours hours) {
  return {
    for (final day in kWorkDayKeys) day: hours[day]!.toJson(),
  };
}

/// Port of web `timeStringToDate` / `dateToTimeString`.
TimeOfDay? timeStringToTimeOfDay(String value) {
  if (!kWorkHoursTimePattern.hasMatch(value)) return null;
  final parts = value.split(':');
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

String timeOfDayToTimeString(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String formatTimeDisplay(String value) {
  if (!kWorkHoursTimePattern.hasMatch(value)) return '--:--';
  return value;
}

/// Used by Menu Health — each open day needs valid HH:mm open + close.
bool isWorkHoursComplete(WorkHours hours) {
  for (final day in kWorkDayKeys) {
    final row = hours[day]!;
    if (row.closed) continue;
    if (row.open.isEmpty || row.close.isEmpty) return false;
    if (!kWorkHoursTimePattern.hasMatch(row.open) ||
        !kWorkHoursTimePattern.hasMatch(row.close)) {
      return false;
    }
  }
  return true;
}

bool isWorkHoursCompleteFromRaw(Map<String, dynamic>? raw) {
  return isWorkHoursComplete(normalizeWorkHours(raw));
}
