import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/json_parsers.dart';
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

MenuActivityActionKindDisplay? resolveActivityActionKind(
  MenuActivityEntry entry,
) {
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

String activityActionKindLabel(
  AppStrings s,
  MenuActivityActionKindDisplay kind,
) {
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
  if (action.isEmpty) {
    return entry.entityType.isNotEmpty ? entry.entityType : '—';
  }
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
    'MENU_SETTINGS_UPDATED': AuditActionCategory.settings,
    'THEME_UPDATED': AuditActionCategory.settings,
    'CONTACT_UPDATED': AuditActionCategory.settings,
    'WORKING_HOURS_UPDATED': AuditActionCategory.settings,
    'MENU_UPDATED': AuditActionCategory.settings,
    'MENU_IMPORTED': AuditActionCategory.import,
    'QR_DOWNLOADED': AuditActionCategory.qr,
    'LOGIN': AuditActionCategory.auth,
    'USER_LOGIN': AuditActionCategory.auth,
  };

  final fromAction = actionMap[entry.actionType.trim().toUpperCase()];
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

/// Badge colors aligned with web `auditLogDisplay.ts` (light mode).
(Color background, Color foreground) auditCategoryBadgeColors(
  AuditActionCategory category,
) {
  return switch (category) {
    AuditActionCategory.category => (
        const Color(0xFFD1FAE5),
        const Color(0xFF047857),
      ),
    AuditActionCategory.item => (
        const Color(0xFFFFEDD5),
        const Color(0xFFC2410C),
      ),
    AuditActionCategory.staff => (
        const Color(0xFFE0E7FF),
        const Color(0xFF4338CA),
      ),
    AuditActionCategory.table => (
        const Color(0xFFCFFAFE),
        const Color(0xFF0E7490),
      ),
    AuditActionCategory.settings => (
        const Color(0xFFE2E8F0),
        const Color(0xFF334155),
      ),
    AuditActionCategory.ad => (
        const Color(0xFFFCE7F3),
        const Color(0xFFBE185D),
      ),
    AuditActionCategory.import => (
        const Color(0xFFEDE9FE),
        const Color(0xFF6D28D9),
      ),
    AuditActionCategory.qr => (
        const Color(0xFFFAE8FF),
        const Color(0xFFA21CAF),
      ),
    AuditActionCategory.auth => (
        const Color(0xFFDBEAFE),
        const Color(0xFF1D4ED8),
      ),
    AuditActionCategory.other => (
        const Color(0xFFF1F5F9),
        const Color(0xFF475569),
      ),
  };
}

(String background, String foreground) auditCategoryColors(
  AuditActionCategory category,
) {
  final (bg, fg) = auditCategoryBadgeColors(category);
  String hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  return (hex(bg), hex(fg));
}

IconData auditCategoryIcon(AuditActionCategory category) {
  return switch (category) {
    AuditActionCategory.category => Icons.grid_view_rounded,
    AuditActionCategory.item => Icons.restaurant_rounded,
    AuditActionCategory.staff => Icons.people_outline_rounded,
    AuditActionCategory.table => Icons.table_bar_rounded,
    AuditActionCategory.settings => Icons.settings_outlined,
    AuditActionCategory.ad => Icons.campaign_outlined,
    AuditActionCategory.import => Icons.auto_awesome_rounded,
    AuditActionCategory.qr => Icons.qr_code_2_rounded,
    AuditActionCategory.auth => Icons.login_rounded,
    AuditActionCategory.other => Icons.schedule_rounded,
  };
}

String resolveAuditTitle(MenuActivityEntry entry) {
  final title = entry.title.trim();
  if (title.isNotEmpty) return title;
  return entry.actionType;
}

/// Matches web `formatRelativeActivityTime`: "relative (hh:mm a)" within 7 days.
String formatAuditActivityTime(String raw, String locale) {
  final parsed = parseFlexibleDateTime(raw);
  if (parsed == null) return raw.trim();
  final now = DateTime.now();
  final diff = now.difference(parsed);
  final absMs = diff.inMilliseconds.abs();
  final daysAgo = (absMs / (1000 * 60 * 60 * 24)).ceil();
  final loc = locale == 'ar' ? 'ar' : 'en';
  final exactTime = DateFormat('hh:mm a', loc).format(parsed);

  if (daysAgo <= 7) {
    final relative = _relativeDistance(diff, locale);
    return '$relative ($exactTime)';
  }

  return DateFormat.yMMMd(loc).add_jm().format(parsed);
}

String _relativeDistance(Duration diff, String locale) {
  final past = !diff.isNegative;
  final d = past ? diff : -diff;
  final isAr = locale == 'ar';

  if (d.inSeconds < 45) {
    return isAr ? 'الآن' : 'just now';
  }
  if (d.inMinutes < 60) {
    final n = d.inMinutes.clamp(1, 59);
    if (isAr) return past ? 'منذ $n دقائق' : 'خلال $n دقائق';
    return past ? '$n minutes ago' : 'in $n minutes';
  }
  if (d.inHours < 24) {
    final n = d.inHours.clamp(1, 23);
    if (isAr) return past ? 'منذ $n ساعات' : 'خلال $n ساعات';
    return past ? '$n hours ago' : 'in $n hours';
  }
  final n = d.inDays.clamp(1, 7);
  if (isAr) return past ? 'منذ $n أيام' : 'خلال $n أيام';
  return past ? '$n days ago' : 'in $n days';
}
