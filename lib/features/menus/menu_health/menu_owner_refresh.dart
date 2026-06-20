import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_providers.dart';
import 'menu_health_provider.dart';

/// Invalidates cached menu detail and re-runs Action Center / health checks.
void refreshMenuOwnerData(WidgetRef ref, int menuId) {
  ref.read(menusRepositoryProvider).invalidateMenuDetailCache(menuId);
  ref.read(menuCatalogRefreshProvider.notifier).bump(menuId);
  ref.read(menuHealthRefreshProvider.notifier).bump();
}
