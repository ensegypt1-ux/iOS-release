import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/owner_api_client.dart';
import '../../features/notifications/data/push_notifications_repository.dart';
import 'firebase_messaging_service.dart';

final pushNotificationsRepositoryProvider =
    Provider<PushNotificationsRepository>((ref) {
  return PushNotificationsRepository(ref.watch(apiClientProvider));
});

final firebaseMessagingServiceProvider =
    FutureProvider<FirebaseMessagingService>((ref) async {
  final service = FirebaseMessagingService(
    repository: ref.watch(pushNotificationsRepositoryProvider),
  );
  ref.onDispose(service.dispose);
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

/// Re-attempts a registration that failed while the app was backgrounded.
Future<void> retryPushRegistrationOnResume(Ref ref) async {
  try {
    final service = await ref.read(firebaseMessagingServiceProvider.future);
    await service.retryRegistrationIfPending();
  } catch (_) {}
}
