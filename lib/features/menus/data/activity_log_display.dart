import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu_activity.dart';

enum ActivityOrderStatus {
  pending,
  confirmed,
  cancelled,
  prepared,
  delivered,
  unknown,
}

enum MenuActivityActionKindDisplay { created, updated, deleted }

MenuActivityActionKindDisplay? resolveActivityActionKind(MenuActivityEntry entry) {
  final action = entry.actionType.trim().toUpperCase();
  if (action.endsWith('_CREATED') || action == 'CREATED') {
    return MenuActivityActionKindDisplay.created;
  }
  if (action.endsWith('_DELETED') || action == 'DELETED') {
    return MenuActivityActionKindDisplay.deleted;
  }
  if (action.endsWith('_UPDATED') ||
      action.contains('UPDATED') ||
      action.contains('TOGGLED') ||
      action.contains('IMPORT')) {
    return MenuActivityActionKindDisplay.updated;
  }
  return null;
}

String activityActionKindLabel(AppStrings s, MenuActivityActionKindDisplay kind) {
  return switch (kind) {
    MenuActivityActionKindDisplay.created => s.t('activityKindCreated'),
    MenuActivityActionKindDisplay.updated => s.t('activityKindUpdated'),
    MenuActivityActionKindDisplay.deleted => s.t('activityKindDeleted'),
  };
}

(String background, String foreground) activityActionKindColors(
  MenuActivityActionKindDisplay kind,
) {
  return switch (kind) {
    MenuActivityActionKindDisplay.created => ('#D1FAE5', '#047857'),
    MenuActivityActionKindDisplay.updated => ('#DBEAFE', '#1D4ED8'),
    MenuActivityActionKindDisplay.deleted => ('#FEE2E2', '#B91C1C'),
  };
}

enum AuditActionCategory {
  category,
  item,
  staff,
  table,
  settings,
  ad,
  import,
  qr,
  auth,
  other,
}

ActivityOrderStatus resolveActivityOrderStatus(MenuActivityEntry entry) {
  final status = entry.status?.trim().toLowerCase();
  return switch (status) {
    'pending' => ActivityOrderStatus.pending,
    'confirmed' => ActivityOrderStatus.confirmed,
    'cancelled' => ActivityOrderStatus.cancelled,
    'prepared' => ActivityOrderStatus.prepared,
    'delivered' => ActivityOrderStatus.delivered,
    _ => ActivityOrderStatus.unknown,
  };
}

(String labelKey, String badgeColor) activityStatusPresentation(
  ActivityOrderStatus status,
) {
  return switch (status) {
    ActivityOrderStatus.pending => ('activityStatusPending', 'amber'),
    ActivityOrderStatus.confirmed => ('activityStatusConfirmed', 'green'),
    ActivityOrderStatus.cancelled => ('activityStatusCancelled', 'red'),
    ActivityOrderStatus.prepared => ('activityStatusPrepared', 'blue'),
    ActivityOrderStatus.delivered => ('activityStatusDelivered', 'purple'),
    ActivityOrderStatus.unknown => ('activityStatusUnknown', 'gray'),
  };
}

String activityActionBadgeLabel(MenuActivityEntry entry, String locale) {
  final action = entry.actionType.trim();
  if (action.isEmpty) return entry.entityType.isNotEmpty ? entry.entityType : '—';
  return action
      .replaceAll('_', ' ')
      .toLowerCase()
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => part[0].toUpperCase() + part.substring(1))
      .join(' ');
}

AuditActionCategory resolveAuditCategory(MenuActivityEntry entry) {
  const entityMap = {
    'category': AuditActionCategory.category,
    'item': AuditActionCategory.item,
    'product': AuditActionCategory.item,
    'staff': AuditActionCategory.staff,
    'employee': AuditActionCategory.staff,
    'table': AuditActionCategory.table,
    'settings': AuditActionCategory.settings,
    'setting': AuditActionCategory.settings,
    'ad': AuditActionCategory.ad,
    'advertisement': AuditActionCategory.ad,
    'import': AuditActionCategory.import,
    'menu': AuditActionCategory.import,
    'qr': AuditActionCategory.qr,
    'auth': AuditActionCategory.auth,
    'login': AuditActionCategory.auth,
  };

  const actionMap = {
    'CATEGORY_CREATED': AuditActionCategory.category,
    'CATEGORY_UPDATED': AuditActionCategory.category,
    'CATEGORY_DELETED': AuditActionCategory.category,
    'ITEM_CREATED': AuditActionCategory.item,
    'ITEM_UPDATED': AuditActionCategory.item,
    'ITEM_DELETED': AuditActionCategory.item,
    'STAFF_CREATED': AuditActionCategory.staff,
    'STAFF_UPDATED': AuditActionCategory.staff,
    'STAFF_DELETED': AuditActionCategory.staff,
    'TABLE_CREATED': AuditActionCategory.table,
    'TABLE_UPDATED': AuditActionCategory.table,
    'TABLE_DELETED': AuditActionCategory.table,
    'AD_CREATED': AuditActionCategory.ad,
    'AD_UPDATED': AuditActionCategory.ad,
    'AD_DELETED': AuditActionCategory.ad,
    'SETTINGS_UPDATED': AuditActionCategory.settings,
    'MENU_IMPORTED': AuditActionCategory.import,
    'QR_DOWNLOADED': AuditActionCategory.qr,
    'LOGIN': AuditActionCategory.auth,
    'USER_LOGIN': AuditActionCategory.auth,
  };

  final fromAction = actionMap[entry.actionType];
  if (fromAction != null) return fromAction;

  final fromEntity = entityMap[entry.entityType.trim().toLowerCase()];
  return fromEntity ?? AuditActionCategory.other;
}

String auditCategoryLabel(AppStrings s, AuditActionCategory category) {
  return switch (category) {
    AuditActionCategory.category => s.t('activityCategoryCategory'),
    AuditActionCategory.item => s.t('activityCategoryItem'),
    AuditActionCategory.staff => s.t('activityCategoryStaff'),
    AuditActionCategory.table => s.t('activityCategoryTable'),
    AuditActionCategory.settings => s.t('activityCategorySettings'),
    AuditActionCategory.ad => s.t('activityCategoryAd'),
    AuditActionCategory.import => s.t('activityCategoryImport'),
    AuditActionCategory.qr => s.t('activityCategoryQr'),
    AuditActionCategory.auth => s.t('activityCategoryAuth'),
    AuditActionCategory.other => s.t('activityCategoryOther'),
  };
}

(String background, String foreground) auditCategoryColors(
  AuditActionCategory category,
) {
  return switch (category) {
    AuditActionCategory.category => ('#D1FAE5', '#047857'),
    AuditActionCategory.item => ('#FFEDD5', '#C2410C'),
    AuditActionCategory.staff => ('#E0E7FF', '#4338CA'),
    AuditActionCategory.table => ('#CFFAFE', '#0E7490'),
    AuditActionCategory.settings => ('#E2E8F0', '#334155'),
    AuditActionCategory.ad => ('#FCE7F3', '#BE185D'),
    AuditActionCategory.import => ('#EDE9FE', '#6D28D9'),
    AuditActionCategory.qr => ('#FAE8FF', '#A21CAF'),
    AuditActionCategory.auth => ('#DBEAFE', '#1D4ED8'),
    AuditActionCategory.other => ('#F1F5F9', '#475569'),
  };
}

String resolveAuditTitle(MenuActivityEntry entry) {
  final title = entry.title.trim();
  if (title.isNotEmpty) return title;
  return entry.actionType;
}
