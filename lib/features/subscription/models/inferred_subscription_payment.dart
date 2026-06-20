import 'subscription_details.dart';

/// One payment row inferred from [SubscriptionDetails] via `GET /owner/user/subscription`.
///
/// Replace this with a dedicated payment-history API model when the backend exposes one.
class InferredSubscriptionPayment {
  const InferredSubscriptionPayment({
    required this.planName,
    required this.billingCycle,
    required this.amount,
    this.paidAt,
  });

  final String planName;
  final String billingCycle;
  final double amount;
  final DateTime? paidAt;

  /// Returns a row when the active subscription indicates a successful paid plan.
  static InferredSubscriptionPayment? fromActiveSubscription(
    SubscriptionDetails? subscription,
  ) {
    if (subscription == null) return null;

    final amount = subscription.amount ?? 0;
    if (amount <= 0) return null;

    final status = (subscription.status ?? '').toLowerCase().trim();
    if (status != 'active') return null;

    final planKey = subscription.resolvedPlanName.toLowerCase().trim();
    if (planKey == 'free') return null;

    final cycle = (subscription.billingCycle ?? '').toLowerCase().trim();
    if (cycle == 'free') return null;

    return InferredSubscriptionPayment(
      planName: subscription.resolvedPlanName,
      billingCycle: subscription.billingCycle ?? '',
      amount: amount,
      paidAt: subscription.startDate ?? subscription.createdAt,
    );
  }
}
