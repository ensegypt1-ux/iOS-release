class PlanModel {
  const PlanModel({
    required this.id,
    required this.name,
    required this.description,
    required this.priceMonthly,
    required this.priceYearly,
    required this.maxMenus,
    required this.maxProductsPerMenu,
    required this.allowCustomDomain,
    required this.hasAds,
    required this.features,
    this.firstMonthlyPrice,
    this.firstYearlyPrice,
    this.eligibleFirstMonthly,
    this.eligibleFirstYearly,
    this.currency,
  });

  final int id;
  final String name;
  final String description;
  final double priceMonthly;
  final double priceYearly;
  final int maxMenus;
  final int maxProductsPerMenu;
  final bool allowCustomDomain;
  final bool hasAds;
  final List<String> features;
  final double? firstMonthlyPrice;
  final double? firstYearlyPrice;
  final bool? eligibleFirstMonthly;
  final bool? eligibleFirstYearly;
  final String? currency;

  String get nameKey => name.toLowerCase().trim();

  bool get isPro => nameKey == 'pro';
  bool get isFree => nameKey == 'free';

  static bool? _parseBool(Object? raw) {
    if (raw == null) return null;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final text = raw.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return null;
  }

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    List<String> features = const [];
    if (rawFeatures is List) {
      features = rawFeatures.map((e) => e.toString()).toList();
    } else if (rawFeatures is String && rawFeatures.trim().isNotEmpty) {
      try {
        final decoded = rawFeatures;
        features = [decoded];
      } catch (_) {
        features = [rawFeatures];
      }
    }

    return PlanModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      priceMonthly: (json['priceMonthly'] as num?)?.toDouble() ?? 0,
      priceYearly: (json['priceYearly'] as num?)?.toDouble() ?? 0,
      maxMenus: (json['maxMenus'] as num?)?.toInt() ?? 1,
      maxProductsPerMenu: (json['maxProductsPerMenu'] as num?)?.toInt() ?? 50,
      allowCustomDomain: json['allowCustomDomain'] == true,
      hasAds: json['hasAds'] == true,
      features: features,
      firstMonthlyPrice: (json['firstMonthlyPrice'] as num?)?.toDouble(),
      firstYearlyPrice: (json['firstYearlyPrice'] as num?)?.toDouble(),
      eligibleFirstMonthly: _parseBool(json['eligibleFirstMonthly']),
      eligibleFirstYearly: _parseBool(json['eligibleFirstYearly']),
      currency: json['currency']?.toString(),
    );
  }
}
