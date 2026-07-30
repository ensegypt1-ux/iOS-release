class PaymentInitiateResult {
  const PaymentInitiateResult({
    required this.redirectUrl,
    required this.orderId,
    required this.paymentId,
    required this.amount,
    required this.currency,
    required this.billingCycle,
    required this.planName,
    required this.subscriptionActivated,
  });

  final String? redirectUrl;
  final String orderId;
  final String paymentId;
  final double amount;
  final String currency;
  final String billingCycle;
  final String planName;
  final bool subscriptionActivated;

  factory PaymentInitiateResult.fromJson(Map<String, dynamic> json) {
    return PaymentInitiateResult(
      redirectUrl: json['redirectUrl']?.toString(),
      orderId: json['order_id']?.toString() ?? '',
      paymentId: json['paymentId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      billingCycle: json['billingCycle']?.toString() ?? '',
      planName: json['planName']?.toString() ?? 'Pro',
      subscriptionActivated: json['subscriptionActivated'] == true,
    );
  }
}

/// Response from `POST /owner/payment/subscription/extra-menus/initiate`.
class ExtraMenusPurchaseResult {
  const ExtraMenusPurchaseResult({
    required this.redirectUrl,
    required this.orderId,
    required this.paymentId,
    required this.amount,
    required this.quantity,
    required this.pricePerMenu,
    required this.currency,
  });

  final String? redirectUrl;
  final String orderId;
  final String paymentId;
  final double amount;
  final int quantity;
  final double pricePerMenu;
  final String currency;

  factory ExtraMenusPurchaseResult.fromJson(Map<String, dynamic> json) {
    return ExtraMenusPurchaseResult(
      redirectUrl: json['redirectUrl']?.toString(),
      orderId: json['order_id']?.toString() ?? '',
      paymentId: json['paymentId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      pricePerMenu: (json['pricePerMenu'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
    );
  }
}

enum PaymentResultPhase { loading, success, pending, failed }

class PaymentRedirectResult {
  const PaymentRedirectResult({
    required this.orderId,
    required this.paymentStatus,
    required this.redirectStatus,
    required this.syncedFromRedirect,
    required this.subscriptionSynced,
    required this.isSuccess,
    required this.isPending,
    this.message,
  });

  final String orderId;
  final String paymentStatus;
  final String redirectStatus;
  final bool syncedFromRedirect;
  final bool subscriptionSynced;
  final bool isSuccess;
  final bool isPending;
  final String? message;

  factory PaymentRedirectResult.fromApi(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    final paymentStatus =
        data['payment_status']?.toString().toLowerCase() ?? '';
    final redirectStatus =
        data['redirect_status']?.toString().toUpperCase() ?? '';
    final synced = data['synced_from_redirect'] == true;
    final subscriptionSynced = data['subscription_synced'] == true;
    final redirectPaid = redirectStatus == 'PAID';

    final isSuccess = paymentStatus == 'completed' ||
        synced ||
        subscriptionSynced ||
        redirectPaid;
    final isPending = !isSuccess && paymentStatus == 'pending';

    return PaymentRedirectResult(
      orderId: data['order_id']?.toString() ?? '',
      paymentStatus: paymentStatus,
      redirectStatus: redirectStatus,
      syncedFromRedirect: synced,
      subscriptionSynced: subscriptionSynced,
      isSuccess: isSuccess,
      isPending: isPending,
      message: json['message']?.toString(),
    );
  }
}
