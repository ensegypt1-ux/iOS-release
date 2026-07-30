import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import '../models/plan.dart';
import '../models/subscription_details.dart';

class SubscriptionRepository {
  SubscriptionRepository(this._client);

  final OwnerApiClient _client;

  Future<List<PlanModel>> fetchPlans() async {
    try {
      final response =
          await _client.get<Map<String, dynamic>>('/owner/user/plans');
      final data = response.data;
      final plansRaw = data?['plans'];
      if (plansRaw is! List) return [];
      return plansRaw
          .whereType<Map>()
          .map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load plans');
    }
  }

  Future<SubscriptionDetails?> fetchSubscription() async {
    try {
      final response =
          await _client.get<Map<String, dynamic>>('/owner/user/subscription');
      final sub = response.data?['subscription'];
      if (sub is! Map<String, dynamic>) return null;
      return SubscriptionDetails.fromJson(sub);
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load subscription');
    }
  }

  /// POST `/owner/user/subscription/downgrade-to-free` — self-service
  /// downgrade from an active paid plan (mirrors web account settings).
  Future<void> downgradeToFree() async {
    try {
      await _client.post<Map<String, dynamic>>(
        '/owner/user/subscription/downgrade-to-free',
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to downgrade plan');
    }
  }
}
