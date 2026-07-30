class SubscriptionDetails {
  const SubscriptionDetails({
    this.planId,
    this.planName,
    this.plan,
    this.status,
    this.billingCycle,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.amount,
    this.maxMenus,
    this.maxProductsPerMenu,
    this.extraMenus = 0,
    this.effectiveMaxMenus,
    this.extraMenuPrice,
    this.extraMenuProratedPrice,
    this.extraMenuShortPeriodWarning = false,
  });

  final int? planId;
  final String? planName;
  final String? plan;
  final String? status;
  final String? billingCycle;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? createdAt;
  final double? amount;
  final int? maxMenus;
  final int? maxProductsPerMenu;
  final int extraMenus;
  final int? effectiveMaxMenus;
  final double? extraMenuPrice;
  final double? extraMenuProratedPrice;
  final bool extraMenuShortPeriodWarning;

  String get resolvedPlanName =>
      (planName ?? plan ?? 'Free').toString().trim();

  factory SubscriptionDetails.fromJson(Map<String, dynamic> json) {
    return SubscriptionDetails(
      planId: (json['planId'] as num?)?.toInt(),
      planName: json['planName']?.toString(),
      plan: json['plan']?.toString(),
      status: json['status']?.toString(),
      billingCycle: json['billingCycle']?.toString(),
      startDate: _parseDate(json['startDate']),
      endDate: _parseDate(json['endDate']),
      createdAt: _parseDate(json['createdAt']),
      amount: (json['amount'] as num?)?.toDouble(),
      maxMenus: (json['maxMenus'] as num?)?.toInt(),
      maxProductsPerMenu: (json['maxProductsPerMenu'] as num?)?.toInt(),
      extraMenus: (json['extraMenus'] as num?)?.toInt() ?? 0,
      effectiveMaxMenus: (json['effectiveMaxMenus'] as num?)?.toInt(),
      extraMenuPrice: (json['extraMenuPrice'] as num?)?.toDouble(),
      extraMenuProratedPrice:
          (json['extraMenuProratedPrice'] as num?)?.toDouble(),
      extraMenuShortPeriodWarning:
          json['extraMenuShortPeriodWarning'] == true,
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }
}
