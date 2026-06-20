import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu_activity.dart';
import 'menu_activity_local_store.dart';

String localEventActionType(LocalMenuActivityEvent event) {
  final entity = switch (event.entityType) {
    MenuActivityEntityType.category => 'CATEGORY',
    MenuActivityEntityType.item => 'ITEM',
    MenuActivityEntityType.table => 'TABLE',
    MenuActivityEntityType.ad => 'AD',
    MenuActivityEntityType.staff => 'STAFF',
    MenuActivityEntityType.settings => 'SETTINGS',
    MenuActivityEntityType.theme => 'THEME',
    MenuActivityEntityType.contact => 'CONTACT',
    MenuActivityEntityType.workingHours => 'WORKING_HOURS',
    MenuActivityEntityType.menu => 'MENU',
    MenuActivityEntityType.import => 'MENU',
    MenuActivityEntityType.order => 'TABLE_CALL',
  };
  final verb = switch (event.actionKind) {
    MenuActivityActionKind.created => 'CREATED',
    MenuActivityActionKind.updated => 'UPDATED',
    MenuActivityActionKind.deleted => 'DELETED',
  };
  return '${entity}_$verb';
}

String localEventEntityType(LocalMenuActivityEvent event) {
  return switch (event.entityType) {
    MenuActivityEntityType.category => 'category',
    MenuActivityEntityType.item => 'item',
    MenuActivityEntityType.table => 'table',
    MenuActivityEntityType.ad => 'ad',
    MenuActivityEntityType.staff => 'staff',
    MenuActivityEntityType.theme => 'settings',
    MenuActivityEntityType.contact => 'settings',
    MenuActivityEntityType.workingHours => 'settings',
    MenuActivityEntityType.settings => 'settings',
    MenuActivityEntityType.menu => 'settings',
    MenuActivityEntityType.import => 'import',
    MenuActivityEntityType.order => 'order',
  };
}

MenuActivityEntry menuActivityEntryFromLocal(
  LocalMenuActivityEvent event,
  AppStrings strings,
) {
  final actionType = localEventActionType(event);
  final entityType = localEventEntityType(event);
  final name = event.entityName ?? '—';
  final title = formatActivityEntryTitle(
    strings,
    actionType: actionType,
    entityType: entityType,
    entityName: name,
  );

  return MenuActivityEntry(
    id: 'local-${event.id}',
    actionType: actionType,
    title: title,
    entityType: entityType,
    entityName: event.entityName,
    createdAt: event.createdAt,
  );
}

String formatActivityEntryTitle(
  AppStrings s, {
  required String actionType,
  required String entityType,
  required String entityName,
}) {
  final name = entityName.trim().isEmpty ? '—' : entityName.trim();
  return switch (actionType) {
    'CATEGORY_CREATED' => s.t('activityActionCategoryCreated').replaceAll('{name}', name),
    'CATEGORY_UPDATED' => s.t('activityActionCategoryUpdated').replaceAll('{name}', name),
    'CATEGORY_DELETED' => s.t('activityActionCategoryDeleted').replaceAll('{name}', name),
    'ITEM_CREATED' => s.t('activityActionItemCreated').replaceAll('{name}', name),
    'ITEM_UPDATED' => s.t('activityActionItemUpdated').replaceAll('{name}', name),
    'ITEM_DELETED' => s.t('activityActionItemDeleted').replaceAll('{name}', name),
    'STAFF_CREATED' => s.t('activityActionStaffCreated').replaceAll('{name}', name),
    'STAFF_UPDATED' => s.t('activityActionStaffUpdated').replaceAll('{name}', name),
    'STAFF_DELETED' => s.t('activityActionStaffDeleted').replaceAll('{name}', name),
    'TABLE_CREATED' => s.t('activityActionTableCreated').replaceAll('{number}', name),
    'TABLE_UPDATED' => s.t('activityActionTableUpdated').replaceAll('{number}', name),
    'TABLE_DELETED' => s.t('activityActionTableDeleted').replaceAll('{number}', name),
    'AD_CREATED' => s.t('activityActionAdCreated').replaceAll('{title}', name),
    'AD_UPDATED' => s.t('activityActionAdUpdated').replaceAll('{title}', name),
    'AD_DELETED' => s.t('activityActionAdDeleted').replaceAll('{title}', name),
    'THEME_UPDATED' => s.t('activityActionThemeUpdated'),
    'CONTACT_UPDATED' => s.t('activityActionContactUpdated'),
    'WORKING_HOURS_UPDATED' => s.t('activityActionWorkingHoursUpdated'),
    'SETTINGS_UPDATED' || 'MENU_UPDATED' => s.t('activityActionSettingsUpdated'),
    'MENU_CREATED' => s.t('activityActionMenuCreated').replaceAll('{name}', name),
    _ => name,
  };
}

Set<String> localEntityKeys(Iterable<LocalMenuActivityEvent> events) {
  return events
      .where((e) => e.entityId != null && e.entityId!.isNotEmpty)
      .map((e) => '${localEventEntityType(e)}:${e.entityId}')
      .toSet();
}

bool shouldSkipAggregatorEntry(
  MenuActivityEntry entry,
  Set<String> localKeys,
) {
  final entityType = entry.entityType.trim().toLowerCase();
  final idMatch = RegExp(r'-(\d+)$').firstMatch(entry.id);
  if (idMatch == null) return false;
  final entityId = idMatch.group(1);
  if (entityId == null) return false;
  return localKeys.contains('$entityType:$entityId');
}

List<MenuActivityEntry> mergeActivityEntries({
  required List<MenuActivityEntry> local,
  required List<MenuActivityEntry> remote,
  required List<MenuActivityEntry> backfill,
  required Set<String> localEntityKeys,
}) {
  final merged = <MenuActivityEntry>[
    ...local,
    ...remote,
    ...backfill.where((e) => !shouldSkipAggregatorEntry(e, localEntityKeys)),
  ];

  merged.sort((a, b) {
    final aMs = DateTime.tryParse(a.createdAt)?.millisecondsSinceEpoch ?? 0;
    final bMs = DateTime.tryParse(b.createdAt)?.millisecondsSinceEpoch ?? 0;
    if (aMs != bMs) return bMs.compareTo(aMs);
    return a.id.compareTo(b.id);
  });

  final seen = <String>{};
  return merged.where((e) => seen.add(e.id)).toList();
}

MenuActivityPage paginateActivityEntries({
  required List<MenuActivityEntry> entries,
  required int page,
  required int limit,
}) {
  final total = entries.length;
  final safeLimit = limit < 1 ? 1 : limit;
  final totalPages = total == 0 ? 1 : (total / safeLimit).ceil();
  final safePage = page.clamp(1, totalPages);
  final start = (safePage - 1) * safeLimit;
  final end = (start + safeLimit).clamp(0, total);
  return MenuActivityPage(
    entries: entries.sublist(start, end),
    totalPages: totalPages,
    page: safePage,
    total: total,
  );
}
