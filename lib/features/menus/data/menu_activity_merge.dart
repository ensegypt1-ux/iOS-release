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
    'CATEGORY_CREATED' =>
      s.t('activityActionCategoryCreated').replaceAll('{name}', name),
    'CATEGORY_UPDATED' =>
      s.t('activityActionCategoryUpdated').replaceAll('{name}', name),
    'CATEGORY_DELETED' =>
      s.t('activityActionCategoryDeleted').replaceAll('{name}', name),
    'ITEM_CREATED' =>
      s.t('activityActionItemCreated').replaceAll('{name}', name),
    'ITEM_UPDATED' =>
      s.t('activityActionItemUpdated').replaceAll('{name}', name),
    'ITEM_DELETED' =>
      s.t('activityActionItemDeleted').replaceAll('{name}', name),
    'STAFF_CREATED' =>
      s.t('activityActionStaffCreated').replaceAll('{name}', name),
    'STAFF_UPDATED' =>
      s.t('activityActionStaffUpdated').replaceAll('{name}', name),
    'STAFF_DELETED' =>
      s.t('activityActionStaffDeleted').replaceAll('{name}', name),
    'TABLE_CREATED' =>
      s.t('activityActionTableCreated').replaceAll('{number}', name),
    'TABLE_UPDATED' =>
      s.t('activityActionTableUpdated').replaceAll('{number}', name),
    'TABLE_DELETED' =>
      s.t('activityActionTableDeleted').replaceAll('{number}', name),
    'AD_CREATED' => s.t('activityActionAdCreated').replaceAll('{title}', name),
    'AD_UPDATED' => s.t('activityActionAdUpdated').replaceAll('{title}', name),
    'AD_DELETED' => s.t('activityActionAdDeleted').replaceAll('{title}', name),
    'THEME_UPDATED' => s.t('activityActionThemeUpdated'),
    'CONTACT_UPDATED' => s.t('activityActionContactUpdated'),
    'WORKING_HOURS_UPDATED' => s.t('activityActionWorkingHoursUpdated'),
    'SETTINGS_UPDATED' ||
    'MENU_UPDATED' ||
    'MENU_SETTINGS_UPDATED' =>
      s.t('activityActionSettingsUpdated'),
    'MENU_CREATED' =>
      s.t('activityActionMenuCreated').replaceAll('{name}', name),
    _ => name,
  };
}
