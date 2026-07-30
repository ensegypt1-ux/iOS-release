import 'package:flutter/material.dart';

import '../../../core/utils/json_parsers.dart';
import '../../../shared/models/menu_activity.dart';
import '../../../theme/app_theme.dart';
import 'table_order_utils.dart';

/// Shared Owner list tabs for table / online orders.
enum OwnerOrdersTab { active, completed, cancelled, history }

enum HistoryDatePreset { today, yesterday, last7, last30, custom }

const kOwnerOrdersPageSize = 15;
const kOwnerActivityPageSize = 20;
const kActiveOrderStatuses = {'pending', 'confirmed', 'prepared'};

/// Max pages fetched per status when assembling the Active tab pool.
const kActiveOrdersMaxPagesPerStatus = 20;

String formatYmd(DateTime d) {
  final local = DateTime(d.year, d.month, d.day);
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

DateTime startOfLocalDay([DateTime? now]) {
  final n = now ?? DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

({DateTime from, DateTime to}) resolveHistoryDateRange({
  required HistoryDatePreset preset,
  DateTime? customFrom,
  DateTime? customTo,
}) {
  final today = startOfLocalDay();
  switch (preset) {
    case HistoryDatePreset.today:
      return (from: today, to: today);
    case HistoryDatePreset.yesterday:
      final y = today.subtract(const Duration(days: 1));
      return (from: y, to: y);
    case HistoryDatePreset.last7:
      return (from: today.subtract(const Duration(days: 6)), to: today);
    case HistoryDatePreset.last30:
      return (from: today.subtract(const Duration(days: 29)), to: today);
    case HistoryDatePreset.custom:
      final from = customFrom ?? today;
      final to = customTo ?? today;
      return from.isBefore(to) ? (from: from, to: to) : (from: to, to: from);
  }
}

/// Server query filters for order list tabs (single `status` only).
///
/// Active / Completed / Cancelled match the web dashboard default: no forced
/// date window. History always sends an explicit local-calendar range.
///
/// Active cannot be expressed as one `status` value (needs pending + confirmed
/// + prepared). Callers must fetch those statuses separately — see
/// [kActiveOrderStatusList].
({String? dateFrom, String? dateTo, String? status}) resolveOrdersTabQuery({
  required OwnerOrdersTab tab,
  required HistoryDatePreset historyPreset,
  DateTime? customFrom,
  DateTime? customTo,
  String? historyStatus,
}) {
  switch (tab) {
    case OwnerOrdersTab.active:
      return (dateFrom: null, dateTo: null, status: null);
    case OwnerOrdersTab.completed:
      return (dateFrom: null, dateTo: null, status: 'delivered');
    case OwnerOrdersTab.cancelled:
      return (dateFrom: null, dateTo: null, status: 'cancelled');
    case OwnerOrdersTab.history:
      final range = resolveHistoryDateRange(
        preset: historyPreset,
        customFrom: customFrom,
        customTo: customTo,
      );
      return (
        dateFrom: formatYmd(range.from),
        dateTo: formatYmd(range.to),
        status: historyStatus,
      );
  }
}

/// Backend accepts a single status; Active needs these three server queries.
const kActiveOrderStatusList = ['pending', 'confirmed', 'prepared'];

bool matchesActiveOrdersTab(MenuActivityEntry entry) {
  final status = resolveListEntryStatus(
    actionDetails: entry.actionDetails,
    orderStatus: entry.status,
  );
  return kActiveOrderStatuses.contains(status);
}

/// Stable list identity for an activity/order row.
String activityEntryKey(MenuActivityEntry entry) {
  return entry.id.isNotEmpty
      ? entry.id
      : '${entry.orderId}_${entry.createdAt}_${entry.actionType}';
}

/// Appends [incoming] skipping ids already in [seenIds]. Mutates [seenIds].
List<MenuActivityEntry> appendUniqueActivityEntries({
  required Set<String> seenIds,
  required List<MenuActivityEntry> incoming,
}) {
  final added = <MenuActivityEntry>[];
  for (final entry in incoming) {
    if (seenIds.add(activityEntryKey(entry))) {
      added.add(entry);
    }
  }
  return added;
}

/// Merges a refetched page into an already loaded list: rows that are already
/// present are replaced with the fresh copy (so status changes show up) and new
/// rows are appended. Used by realtime refreshes, which must not clear the list
/// or reset pagination.
void mergeRefreshedActivityEntries({
  required List<MenuActivityEntry> target,
  required Set<String> seenIds,
  required List<MenuActivityEntry> incoming,
}) {
  final indexByKey = <String, int>{};
  for (var i = 0; i < target.length; i++) {
    indexByKey[activityEntryKey(target[i])] = i;
  }

  for (final entry in incoming) {
    final key = activityEntryKey(entry);
    final existing = indexByKey[key];
    if (existing != null) {
      target[existing] = entry;
      continue;
    }
    target.add(entry);
    indexByKey[key] = target.length - 1;
    seenIds.add(key);
  }
}

/// Replaces the loaded rows wholesale (authoritative refetch of page 1).
void replaceActivityEntries({
  required List<MenuActivityEntry> target,
  required Set<String> seenIds,
  required List<MenuActivityEntry> incoming,
}) {
  target
    ..clear()
    ..addAll(incoming);
  seenIds
    ..clear()
    ..addAll(incoming.map(activityEntryKey));
}

void sortNewestActivityFirst(List<MenuActivityEntry> entries) {
  entries.sort((a, b) {
    final at = parseFlexibleDateTime(a.createdAt)?.millisecondsSinceEpoch ?? 0;
    final bt = parseFlexibleDateTime(b.createdAt)?.millisecondsSinceEpoch ?? 0;
    return bt.compareTo(at);
  });
}

bool entryInLocalDateRange(
  MenuActivityEntry entry, {
  required DateTime from,
  required DateTime to,
}) {
  final dt = parseFlexibleDateTime(entry.createdAt);
  if (dt == null) return false;
  final day = DateTime(dt.year, dt.month, dt.day);
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  return !day.isBefore(start) && !day.isAfter(end);
}

class OwnerFilterChip extends StatelessWidget {
  const OwnerFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class OwnerListFooter extends StatelessWidget {
  const OwnerListFooter({
    super.key,
    required this.loadingMore,
    required this.loadMoreError,
    required this.errorLabel,
    required this.retryLabel,
    required this.onRetry,
  });

  final bool loadingMore;
  final bool loadMoreError;
  final String errorLabel;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loadMoreError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Text(
              errorLabel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            TextButton(onPressed: onRetry, child: Text(retryLabel)),
          ],
        ),
      );
    }
    if (loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return const SizedBox.shrink();
  }
}
