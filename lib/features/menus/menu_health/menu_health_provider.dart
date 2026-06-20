import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/menu_health_storage.dart';
import '../../../core/network/owner_api_client.dart';
import '../../auth/providers/auth_providers.dart';
import 'menu_health_evaluator.dart';
import 'menu_health_models.dart';

final menuHealthStorageProvider = FutureProvider<MenuHealthStorage>((ref) {
  return MenuHealthStorage.create();
});

final menuHealthProvider =
    FutureProvider.family<MenuHealthSnapshot, int>((ref, menuId) async {
  ref.watch(menuCatalogRefreshProvider);
  ref.watch(menuHealthRefreshProvider);

  final storage = await ref.watch(menuHealthStorageProvider.future);
  final locale = ref.watch(localeProvider);
  final menusRepo = ref.watch(menusRepositoryProvider);
  final itemsRepo = ref.watch(itemsRepositoryProvider);
  final categoriesRepo = ref.watch(categoriesRepositoryProvider);

  final detail = await menusRepo.fetchMenuDetail(menuId, forceRefresh: true);

  final items = await itemsRepo.fetchAllItems(
    menuId: menuId,
    locale: locale,
  );
  final categories = await categoriesRepo.fetchAllCategories(
    menuId: menuId,
    locale: locale,
  );

  final qrDownloaded = storage.isQrDownloaded(menuId);

  return buildMenuHealthSnapshot(
    input: MenuHealthInput(
      detail: detail,
      items: items,
      categories: categories,
      qrDownloaded: qrDownloaded,
    ),
    storage: storage,
  );
});

/// Bumped after media save, settings save, catalog changes, QR download, snooze.
final menuHealthRefreshProvider =
    NotifierProvider<MenuHealthRefreshRegistry, int>(
  MenuHealthRefreshRegistry.new,
);

class MenuHealthRefreshRegistry extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
