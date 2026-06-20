import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../data/subscription_repository.dart';
import '../models/plan.dart';
import '../models/subscription_details.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(ref.watch(apiClientProvider));
});

class SubscriptionPageData {
  const SubscriptionPageData({
    required this.plans,
    required this.subscription,
  });

  final List<PlanModel> plans;
  final SubscriptionDetails? subscription;
}

final subscriptionPageDataProvider =
    FutureProvider.autoDispose<SubscriptionPageData>((ref) async {
  final repo = ref.watch(subscriptionRepositoryProvider);
  final results = await Future.wait([
    repo.fetchPlans(),
    repo.fetchSubscription(),
  ]);
  return SubscriptionPageData(
    plans: results[0] as List<PlanModel>,
    subscription: results[1] as SubscriptionDetails?,
  );
});
