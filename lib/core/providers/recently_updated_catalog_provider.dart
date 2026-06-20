import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mobile-only UX: last edited product id per menu (session memory).
final recentlyUpdatedItemIdProvider =
    NotifierProvider<RecentlyUpdatedItemRegistry, Map<int, int?>>(
  RecentlyUpdatedItemRegistry.new,
);

class RecentlyUpdatedItemRegistry extends Notifier<Map<int, int?>> {
  @override
  Map<int, int?> build() => {};

  void set(int menuId, int? itemId) {
    state = {...state, menuId: itemId};
  }

  int? forMenu(int menuId) => state[menuId];
}

/// Mobile-only UX: last edited category id per menu (session memory).
final recentlyUpdatedCategoryIdProvider =
    NotifierProvider<RecentlyUpdatedCategoryRegistry, Map<int, int?>>(
  RecentlyUpdatedCategoryRegistry.new,
);

class RecentlyUpdatedCategoryRegistry extends Notifier<Map<int, int?>> {
  @override
  Map<int, int?> build() => {};

  void set(int menuId, int? categoryId) {
    state = {...state, menuId: categoryId};
  }

  int? forMenu(int menuId) => state[menuId];
}
