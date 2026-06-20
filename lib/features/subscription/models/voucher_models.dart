class VoucherModel {
  const VoucherModel({
    required this.id,
    required this.code,
    required this.type,
    this.discountType,
    this.discountValue,
    this.durationUnit,
    this.durationValue,
    this.billingCycle,
    this.maxUses = 0,
    this.usedCount = 0,
    this.isActive = true,
    this.description,
  });

  final int id;
  final String code;
  final String type;
  final String? discountType;
  final num? discountValue;
  final String? durationUnit;
  final num? durationValue;
  final String? billingCycle;
  final int maxUses;
  final int usedCount;
  final bool isActive;
  final String? description;

  bool get isDiscount => type == 'discount';
  bool get isDuration => type == 'duration';

  factory VoucherModel.fromJson(Map<String, dynamic> json) {
    return VoucherModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      discountType: json['discountType']?.toString(),
      discountValue: json['discountValue'] as num?,
      durationUnit: json['durationUnit']?.toString(),
      durationValue: json['durationValue'] as num?,
      billingCycle: json['billingCycle']?.toString(),
      maxUses: (json['maxUses'] as num?)?.toInt() ?? 0,
      usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] != false,
      description: json['description']?.toString(),
    );
  }
}

class VoucherValidationResult {
  const VoucherValidationResult({
    required this.voucher,
    this.originalPrice,
    this.discountedPrice,
    this.discountAmount,
  });

  final VoucherModel voucher;
  final num? originalPrice;
  final num? discountedPrice;
  final num? discountAmount;

  factory VoucherValidationResult.fromJson(Map<String, dynamic> json) {
    final voucherRaw = json['voucher'];
    return VoucherValidationResult(
      voucher: voucherRaw is Map<String, dynamic>
          ? VoucherModel.fromJson(voucherRaw)
          : const VoucherModel(id: 0, code: '', type: ''),
      originalPrice: json['originalPrice'] as num?,
      discountedPrice: json['discountedPrice'] as num?,
      discountAmount: json['discountAmount'] as num?,
    );
  }
}

class VoucherRedeemResult {
  const VoucherRedeemResult({
    required this.success,
    this.extended = false,
    this.message,
  });

  final bool success;
  final bool extended;
  final String? message;
}
