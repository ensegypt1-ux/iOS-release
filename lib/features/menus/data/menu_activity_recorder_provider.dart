import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'menu_activity_local_store.dart';

final menuActivityLocalStoreProvider = Provider<MenuActivityLocalStore>((ref) {
  throw UnimplementedError(
    'menuActivityLocalStoreProvider must be overridden in main.dart',
  );
});

final menuActivityRecorderProvider = Provider<MenuActivityRecorder>((ref) {
  final recorder = MenuActivityRecorder(
    ref.watch(menuActivityLocalStoreProvider),
  );
  recorder.onRecorded = () =>
      ref.read(activityLogRefreshProvider.notifier).bump();
  return recorder;
});

/// Bumped after any recorded menu activity so the log screen can reload.
final activityLogRefreshProvider =
    NotifierProvider<ActivityLogRefreshRegistry, int>(
      ActivityLogRefreshRegistry.new,
    );

class ActivityLogRefreshRegistry extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

Future<void> recordMenuActivity(
  Ref ref, {
  required int menuId,
  required MenuActivityActionKind actionKind,
  required MenuActivityEntityType entityType,
  String? entityId,
  String? entityName,
}) async {
  try {
    await ref
        .read(menuActivityRecorderProvider)
        .record(
          menuId: menuId,
          actionKind: actionKind,
          entityType: entityType,
          entityId: entityId,
          entityName: entityName,
        );
    ref.read(activityLogRefreshProvider.notifier).bump();
  } catch (_) {
    // Activity logging must never block mutations.
  }
}
