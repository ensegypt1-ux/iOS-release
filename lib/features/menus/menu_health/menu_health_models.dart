enum MenuHealthSeverity {
  critical,
  important,
  suggestion;

  int get sortOrder => switch (this) {
        MenuHealthSeverity.critical => 0,
        MenuHealthSeverity.important => 1,
        MenuHealthSeverity.suggestion => 2,
      };
}

/// Known action ids — used for snooze keys and deep links.
abstract final class MenuHealthActionIds {
  static const menuPaused = 'menu_paused';
  static const menuEmpty = 'menu_empty';
  static const noActiveItems = 'no_active_items';
  static const missingContact = 'missing_contact_info';
  static const missingDescription = 'missing_description';
  static const workingHoursIncomplete = 'working_hours_incomplete';
  static const missingItemImages = 'missing_item_images';
  static const missingItemDescriptions = 'missing_item_descriptions';
  static const emptyCategories = 'empty_categories';
  static const qrNotDownloaded = 'qr_not_downloaded';
}

class MenuHealthAction {
  const MenuHealthAction({
    required this.id,
    required this.severity,
    required this.titleKey,
    required this.reasonKey,
    required this.route,
    this.count,
    this.snoozable = true,
  });

  final String id;
  final MenuHealthSeverity severity;
  final String titleKey;
  final String reasonKey;
  final String route;
  final int? count;
  final bool snoozable;
}

class MenuHealthSnapshot {
  const MenuHealthSnapshot({
    required this.actions,
    required this.evaluatedAt,
  });

  final List<MenuHealthAction> actions;
  final DateTime evaluatedAt;

  int get openCount => actions.length;

  List<MenuHealthAction> topActions({int limit = 5}) {
    final sorted = [...actions]
      ..sort((a, b) {
        final sev = a.severity.sortOrder.compareTo(b.severity.sortOrder);
        if (sev != 0) return sev;
        return a.id.compareTo(b.id);
      });
    return sorted.take(limit).toList();
  }
}
