import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/owner_api_client.dart';
import '../storage/device_id_storage.dart';
import '../../features/notifications/data/push_notifications_repository.dart';
import 'firebase_messaging_service.dart';

final deviceIdStorageProvider = FutureProvider<DeviceIdStorage>((ref) {
  return DeviceIdStorage.create();
});

final pushNotificationsRepositoryProvider =
    Provider<PushNotificationsRepository>((ref) {
  return PushNotificationsRepository(ref.watch(apiClientProvider));
});

final firebaseMessagingServiceProvider =
    FutureProvider<FirebaseMessagingService>((ref) async {
  final deviceStorage = await ref.watch(deviceIdStorageProvider.future);
  final service = FirebaseMessagingService(
    repository: ref.watch(pushNotificationsRepositoryProvider),
    deviceIdStorage: deviceStorage,
  );
  await service.initialize();
  return service;
});

Future<void> syncPushRegistrationForAuth(Ref ref) async {
  try {
    final service = await ref.read(firebaseMessagingServiceProvider.future);
    await service.syncRegistrationForAuthenticatedUser();
  } catch (_) {}
}

Future<void> unregisterPushForLogout(Ref ref) async {
  try {
    final service = await ref.read(firebaseMessagingServiceProvider.future);
    await service.unregisterCurrentDevice();
  } catch (_) {}
}
