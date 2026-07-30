import '../../../core/menu/work_hours.dart';
import '../../../core/storage/menu_health_storage.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/models/menu_item.dart';
import 'menu_health_models.dart';

class MenuHealthInput {
  const MenuHealthInput({
    required this.detail,
    required this.items,
    required this.categories,
    required this.qrDownloaded,
  });

  final MenuDetailResponse detail;
  final List<MenuItemModel> items;
  final List<CategoryModel> categories;
  final bool qrDownloaded;
}

bool _isBlank(String? value) => value == null || value.trim().isEmpty;

bool _hasContactInfo(MenuModel menu) {
  return !_isBlank(menu.phone) || !_isBlank(menu.socialWhatsapp);
}

bool _hasMenuDescription(MenuModel menu) {
  return !_isBlank(menu.descriptionAr) || !_isBlank(menu.descriptionEn);
}

bool _itemMissingImage(MenuItemModel item) => _isBlank(item.image);

bool _itemMissingDescription(MenuItemModel item) {
  return _isBlank(item.descriptionAr) && _isBlank(item.descriptionEn);
}

int _countItemsMissingImages(List<MenuItemModel> items) =>
    items.where(_itemMissingImage).length;

int _countItemsMissingDescriptions(List<MenuItemModel> items) =>
    items.where(_itemMissingDescription).length;

int _countEmptyCategories(
  List<CategoryModel> categories,
  List<MenuItemModel> items,
) {
  if (categories.isEmpty) return 0;
  final counts = <int, int>{};
  for (final item in items) {
    final cid = item.categoryId;
    if (cid != null) {
      counts[cid] = (counts[cid] ?? 0) + 1;
    }
  }
  return categories.where((c) => (counts[c.id] ?? 0) == 0).length;
}

List<MenuHealthAction> evaluateMenuHealthActions(MenuHealthInput input) {
  final menu = input.detail.menu;
  final actions = <MenuHealthAction>[];
  // Prefer concrete lists when loaded; otherwise use detail summary counts so
  // hub health does not require a full catalog for empty / paused checks.
  final totalItems = input.items.isNotEmpty
      ? input.items.length
      : input.detail.itemsCount;
  final activeItems = input.items.isNotEmpty
      ? input.items.where((item) => item.isAvailable).length
      : input.detail.activeItemsCount;

  if (!menu.isActive) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.menuPaused,
        severity: MenuHealthSeverity.critical,
        titleKey: 'menuHealthPausedTitle',
        reasonKey: 'menuHealthPausedReason',
        route: '/menus/${menu.id}/settings',
        snoozable: false,
      ),
    );
  }

  if (totalItems == 0) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.menuEmpty,
        severity: MenuHealthSeverity.important,
        titleKey: 'menuHealthEmptyMenuTitle',
        reasonKey: 'menuHealthEmptyMenuReason',
        route: '/menus/${menu.id}/import',
      ),
    );
  } else if (activeItems == 0) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.noActiveItems,
        severity: MenuHealthSeverity.important,
        titleKey: 'menuHealthNoActiveItemsTitle',
        reasonKey: 'menuHealthNoActiveItemsReason',
        route: '/menus/${menu.id}/items?availability=false',
      ),
    );
  }

  if (!_hasContactInfo(menu)) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.missingContact,
        severity: MenuHealthSeverity.important,
        titleKey: 'menuHealthMissingContactTitle',
        reasonKey: 'menuHealthMissingContactReason',
        route: '/menus/${menu.id}/settings/media',
      ),
    );
  }

  if (!_hasMenuDescription(menu)) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.missingDescription,
        severity: MenuHealthSeverity.suggestion,
        titleKey: 'menuHealthMissingDescriptionTitle',
        reasonKey: 'menuHealthMissingDescriptionReason',
        route: '/menus/${menu.id}/settings',
      ),
    );
  }

  if (!isWorkHoursCompleteFromRaw(menu.workingHours)) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.workingHoursIncomplete,
        severity: MenuHealthSeverity.important,
        titleKey: 'menuHealthWorkingHoursTitle',
        reasonKey: 'menuHealthWorkingHoursReason',
        route: '/menus/${menu.id}/settings/media?focus=hours',
      ),
    );
  }

  if (totalItems > 0 && input.items.isNotEmpty) {
    final missingImages = _countItemsMissingImages(input.items);
    if (missingImages > 0) {
      actions.add(
        MenuHealthAction(
          id: MenuHealthActionIds.missingItemImages,
          severity: MenuHealthSeverity.suggestion,
          titleKey: 'menuHealthMissingImagesTitle',
          reasonKey: 'menuHealthMissingImagesReason',
          route: '/menus/${menu.id}/items?healthFilter=noImage',
          count: missingImages,
        ),
      );
    }

    final missingDescriptions = _countItemsMissingDescriptions(input.items);
    if (missingDescriptions > 0) {
      actions.add(
        MenuHealthAction(
          id: MenuHealthActionIds.missingItemDescriptions,
          severity: MenuHealthSeverity.suggestion,
          titleKey: 'menuHealthMissingItemDescriptionsTitle',
          reasonKey: 'menuHealthMissingItemDescriptionsReason',
          route: '/menus/${menu.id}/items?healthFilter=noDescription',
          count: missingDescriptions,
        ),
      );
    }
  }

  if (input.categories.isNotEmpty && input.items.isNotEmpty) {
    final emptyCats = _countEmptyCategories(input.categories, input.items);
    if (emptyCats > 0) {
      actions.add(
        MenuHealthAction(
          id: MenuHealthActionIds.emptyCategories,
          severity: MenuHealthSeverity.important,
          titleKey: 'menuHealthEmptyCategoriesTitle',
          reasonKey: 'menuHealthEmptyCategoriesReason',
          route: '/menus/${menu.id}/categories',
          count: emptyCats,
        ),
      );
    }
  }

  if (!input.qrDownloaded) {
    actions.add(
      MenuHealthAction(
        id: MenuHealthActionIds.qrNotDownloaded,
        severity: MenuHealthSeverity.suggestion,
        titleKey: 'menuHealthQrNotDownloadedTitle',
        reasonKey: 'menuHealthQrNotDownloadedReason',
        route: '/menus/${menu.id}/share',
      ),
    );
  }

  return actions;
}

MenuHealthSnapshot buildMenuHealthSnapshot({
  required MenuHealthInput input,
  required MenuHealthStorage storage,
}) {
  final raw = evaluateMenuHealthActions(input);
  final visible = raw
      .where(
        (a) => !a.snoozable || !storage.isSnoozed(input.detail.menu.id, a.id),
      )
      .toList();

  return MenuHealthSnapshot(actions: visible, evaluatedAt: DateTime.now());
}
