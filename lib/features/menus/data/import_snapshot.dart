import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/category.dart';
import '../../../shared/models/menu_item.dart';
import '../../auth/providers/auth_providers.dart';

class MenuSnapshotCategory {
  const MenuSnapshotCategory({
    required this.id,
    required this.nameAr,
    required this.nameEn,
  });

  final int id;
  final String nameAr;
  final String nameEn;
}

class MenuSnapshotItem {
  const MenuSnapshotItem({
    required this.id,
    required this.categoryId,
    required this.nameAr,
    required this.nameEn,
    required this.price,
  });

  final int id;
  final int categoryId;
  final String nameAr;
  final String nameEn;
  final double price;
}

class MenuSnapshot {
  const MenuSnapshot({
    this.categories = const [],
    this.items = const [],
  });

  final List<MenuSnapshotCategory> categories;
  final List<MenuSnapshotItem> items;
}

Future<MenuSnapshot> fetchMenuSnapshot(
  WidgetRef ref, {
  required int menuId,
  required String locale,
}) async {
  final categoriesRepo = ref.read(categoriesRepositoryProvider);
  final itemsRepo = ref.read(itemsRepositoryProvider);

  final allCategories = <CategoryModel>[];
  var catPage = 1;
  while (true) {
    final result = await categoriesRepo.fetchCategories(
      menuId: menuId,
      page: catPage,
      limit: 50,
      locale: locale,
    );
    allCategories.addAll(result.categories);
    if (catPage >= result.pagination.totalPages) break;
    catPage++;
  }

  final allItems = <MenuItemModel>[];
  var itemPage = 1;
  while (true) {
    final result = await itemsRepo.fetchItems(
      menuId: menuId,
      page: itemPage,
      limit: 50,
      locale: locale,
    );
    allItems.addAll(result.items);
    if (itemPage >= result.pagination.totalPages) break;
    itemPage++;
  }

  return MenuSnapshot(
    categories: allCategories
        .map(
          (c) => MenuSnapshotCategory(
            id: c.id,
            nameAr: c.nameAr,
            nameEn: c.nameEn,
          ),
        )
        .toList(),
    items: allItems
        .where((i) => i.categoryId != null)
        .map(
          (i) => MenuSnapshotItem(
            id: i.id,
            categoryId: i.categoryId!,
            nameAr: i.nameAr,
            nameEn: i.nameEn,
            price: i.price,
          ),
        )
        .toList(),
  );
}
