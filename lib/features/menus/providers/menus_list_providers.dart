import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bumped after menu delete or other list mutations so [MenusListScreen] refetches.
final menusListRefreshProvider =
    NotifierProvider<MenusListRefreshNotifier, int>(MenusListRefreshNotifier.new);

class MenusListRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// One-shot snackbar message shown when returning to the menus list (e.g. after delete).
final menusListNoticeProvider =
    NotifierProvider<MenusListNoticeNotifier, String?>(MenusListNoticeNotifier.new);

class MenusListNoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String message) => state = message;

  void clear() => state = null;
}

void notifyMenusListChanged(WidgetRef ref, {String? successMessage}) {
  ref.read(menusListRefreshProvider.notifier).bump();
  if (successMessage != null && successMessage.isNotEmpty) {
    ref.read(menusListNoticeProvider.notifier).show(successMessage);
  }
}
