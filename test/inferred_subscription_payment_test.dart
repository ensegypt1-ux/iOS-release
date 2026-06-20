import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/features/subscription/models/inferred_subscription_payment.dart';
import 'package:ens_owner_app/features/subscription/models/subscription_details.dart';

void main() {
  group('InferredSubscriptionPayment.fromActiveSubscription', () {
    test('returns row for active paid Pro subscription', () {
      final sub = SubscriptionDetails(
        planName: 'Pro',
        status: 'active',
        billingCycle: 'monthly',
        startDate: DateTime.utc(2026, 6, 17),
        amount: 99,
      );

      final payment = InferredSubscriptionPayment.fromActiveSubscription(sub);

      expect(payment, isNotNull);
      expect(payment!.planName, 'Pro');
      expect(payment.amount, 99);
      expect(payment.billingCycle, 'monthly');
      expect(payment.paidAt, DateTime.utc(2026, 6, 17));
    });

    test('uses createdAt when startDate is missing', () {
      final sub = SubscriptionDetails(
        planName: 'Pro',
        status: 'active',
        billingCycle: 'yearly',
        createdAt: DateTime.utc(2026, 1, 5),
        amount: 990,
      );

      final payment = InferredSubscriptionPayment.fromActiveSubscription(sub);

      expect(payment?.paidAt, DateTime.utc(2026, 1, 5));
    });

    test('returns null for free plan', () {
      final sub = SubscriptionDetails(
        planName: 'Free',
        status: 'active',
        billingCycle: 'free',
        amount: 0,
      );

      expect(InferredSubscriptionPayment.fromActiveSubscription(sub), isNull);
    });

    test('returns null when amount is zero', () {
      final sub = SubscriptionDetails(
        planName: 'Pro',
        status: 'active',
        billingCycle: 'monthly',
        amount: 0,
      );

      expect(InferredSubscriptionPayment.fromActiveSubscription(sub), isNull);
    });

    test('returns null when subscription is not active', () {
      final sub = SubscriptionDetails(
        planName: 'Pro',
        status: 'expired',
        billingCycle: 'monthly',
        amount: 99,
      );

      expect(InferredSubscriptionPayment.fromActiveSubscription(sub), isNull);
    });
  });
}
