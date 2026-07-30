import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/storage/menu_health_storage.dart';
import '../../../features/auth/providers/auth_providers.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/menu_item.dart';
import 'menu_health_evaluator.dart';
import 'menu_health_models.dart';

/// Bounded in-memory health snapshots. Evicted on logout via [clearMenuHealthCache]
/// and when TTL / epoch no longer match.
const Duration kMenuHealthCacheTtl = Duration(minutes: 5);

class _MenuHealthCacheEntry {
  const _MenuHealthCacheEntry({
    required this.snapshot,
    required this.catalogEpoch,
    required this.healthEpoch,
    required this.cachedAt,
  });

  final MenuHealthSnapshot snapshot;
  final int catalogEpoch;
  final int healthEpoch;
  final DateTime cachedAt;

  bool isValid({
    required int catalogEpoch,
    required int healthEpoch,
    required DateTime now,
  }) {
    if (this.catalogEpoch != catalogEpoch) return false;
    if (this.healthEpoch != healthEpoch) return false;
    return now.difference(cachedAt) < kMenuHealthCacheTtl;
  }
}

final Map<int, _MenuHealthCacheEntry> _menuHealthCache = {};

/// Clears cached health snapshots (call on logout / account switch).
void clearMenuHealthCache() => _menuHealthCache.clear();

final menuHealthStorageProvider = FutureProvider<MenuHealthStorage>((ref) {
  return MenuHealthStorage.create();
});

/// Menu health for the hub / action center.
///
/// - Reuses [MenusRepository] detail cache (no force-refresh).
/// - Uses detail summary counts for empty / active-item checks.
/// - Loads full catalog only when needed for image/description/empty-category
///   checks, and only when the bounded cache misses or is invalidated.
/// - [autoDispose] + short keepAlive so inactive menus are evicted.
final menuHealthProvider = FutureProvider.autoDispose
    .family<MenuHealthSnapshot, int>((ref, menuId) async {
      final catalogEpoch = ref.watch(
        menuCatalogRefreshProvider.select((map) => map[menuId] ?? 0),
      );
      final healthEpoch = ref.watch(menuHealthRefreshProvider);

      // Keep the provider alive briefly after the last listener leaves so tab
      // switches / brief navigations do not thrash the network.
      final link = ref.keepAlive();
      Timer? disposeTimer;
      ref.onCancel(() {
        disposeTimer?.cancel();
        disposeTimer = Timer(const Duration(seconds: 30), link.close);
      });
      ref.onResume(() {
        disposeTimer?.cancel();
        disposeTimer = null;
      });
      ref.onDispose(() {
        disposeTimer?.cancel();
      });

      final now = DateTime.now();
      final cached = _menuHealthCache[menuId];
      if (cached != null &&
          cached.isValid(
            catalogEpoch: catalogEpoch,
            healthEpoch: healthEpoch,
            now: now,
          )) {
        return cached.snapshot;
      }

      final storage = await ref.watch(menuHealthStorageProvider.future);
      final locale = ref.watch(localeProvider);
      final menusRepo = ref.watch(menusRepositoryProvider);
      final itemsRepo = ref.watch(itemsRepositoryProvider);
      final categoriesRepo = ref.watch(categoriesRepositoryProvider);

      // Prefer repository cache — do not force-refresh on every watch.
      final detail = await menusRepo.fetchMenuDetail(menuId);
      final qrDownloaded = storage.isQrDownloaded(menuId);

      var items = const <MenuItemModel>[];
      var categories = const <CategoryModel>[];

      // Catalog-dependent checks only when the menu has items (per detail summary).
      // Empty menus skip multi-page catalog fetches entirely.
      final needsCatalogChecks = detail.itemsCount > 0;
      if (needsCatalogChecks) {
        items = await itemsRepo.fetchAllItems(menuId: menuId, locale: locale);
        categories = await categoriesRepo.fetchAllCategories(
          menuId: menuId,
          locale: locale,
        );
      }

      final snapshot = buildMenuHealthSnapshot(
        input: MenuHealthInput(
          detail: detail,
          items: items,
          categories: categories,
          qrDownloaded: qrDownloaded,
        ),
        storage: storage,
      );

      _menuHealthCache[menuId] = _MenuHealthCacheEntry(
        snapshot: snapshot,
        catalogEpoch: catalogEpoch,
        healthEpoch: healthEpoch,
        cachedAt: DateTime.now(),
      );

      return snapshot;
    });

/// Bumped after media save, settings save, catalog changes, QR download, snooze.
final menuHealthRefreshProvider =
    NotifierProvider<MenuHealthRefreshRegistry, int>(
      MenuHealthRefreshRegistry.new,
    );

class MenuHealthRefreshRegistry extends Notifier<int> {
  @override
  int build() => 0;

  void bump() {
    // Epoch change invalidates in-memory health cache entries on next read.
    _menuHealthCache.clear();
    state++;
  }
}
