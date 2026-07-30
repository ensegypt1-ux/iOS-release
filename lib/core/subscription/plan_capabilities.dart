/// Mirrors web `src/types/PlanCapabilities.ts`.
class PlanCapabilities {
  const PlanCapabilities({
    required this.aiMenuImport,
    required this.tableOrderingQr,
    required this.liveOrderNotifications,
    required this.staffAndTables,
    required this.advancedDeliveryMaps,
    required this.maxAdsPerMenu,
    required this.allowedThemes,
  });

  final bool aiMenuImport;
  final bool tableOrderingQr;
  final bool liveOrderNotifications;
  final bool staffAndTables;
  final bool advancedDeliveryMaps;

  /// -1 = unlimited
  final int maxAdsPerMenu;
  final List<String> allowedThemes;

  static const freeDefaults = PlanCapabilities(
    aiMenuImport: true,
    tableOrderingQr: false,
    liveOrderNotifications: false,
    staffAndTables: false,
    advancedDeliveryMaps: false,
    maxAdsPerMenu: 1,
    allowedThemes: ['default', 'coffee'],
  );

  static const proDefaults = PlanCapabilities(
    aiMenuImport: true,
    tableOrderingQr: true,
    liveOrderNotifications: true,
    staffAndTables: true,
    advancedDeliveryMaps: true,
    maxAdsPerMenu: -1,
    allowedThemes: [
      'default',
      'coffee',
      'neon',
      'sky',
      'waffle',
      'vanilla',
      'onecard',
    ],
  );

  bool get unlimitedAds => maxAdsPerMenu < 0;

  bool isThemeAllowed(String? theme) {
    final id = (theme ?? 'default').trim().toLowerCase();
    if (id.isEmpty) return allowedThemes.contains('default');
    return allowedThemes.map((e) => e.toLowerCase()).contains(id);
  }

  factory PlanCapabilities.normalize(
    Object? raw, {
    PlanCapabilities fallback = freeDefaults,
  }) {
    if (raw is! Map) {
      return PlanCapabilities(
        aiMenuImport: fallback.aiMenuImport,
        tableOrderingQr: fallback.tableOrderingQr,
        liveOrderNotifications: fallback.liveOrderNotifications,
        staffAndTables: fallback.staffAndTables,
        advancedDeliveryMaps: fallback.advancedDeliveryMaps,
        maxAdsPerMenu: fallback.maxAdsPerMenu,
        allowedThemes: List<String>.from(fallback.allowedThemes),
      );
    }
    final o = Map<String, dynamic>.from(raw);
    final themes = o['allowedThemes'] is List
        ? (o['allowedThemes'] as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList()
        : fallback.allowedThemes;
    final maxAds = o['maxAdsPerMenu'];
    return PlanCapabilities(
      aiMenuImport: o['aiMenuImport'] == true ||
          (o['aiMenuImport'] == null && fallback.aiMenuImport),
      tableOrderingQr: o['tableOrderingQr'] == true ||
          (o['tableOrderingQr'] == null && fallback.tableOrderingQr),
      liveOrderNotifications: o['liveOrderNotifications'] == true ||
          (o['liveOrderNotifications'] == null &&
              fallback.liveOrderNotifications),
      staffAndTables: o['staffAndTables'] == true ||
          (o['staffAndTables'] == null && fallback.staffAndTables),
      advancedDeliveryMaps: o['advancedDeliveryMaps'] == true ||
          (o['advancedDeliveryMaps'] == null && fallback.advancedDeliveryMaps),
      maxAdsPerMenu: maxAds is num
          ? maxAds.toInt()
          : int.tryParse(maxAds?.toString() ?? '') ?? fallback.maxAdsPerMenu,
      allowedThemes: themes.isNotEmpty
          ? themes
          : List<String>.from(fallback.allowedThemes),
    );
  }

  Map<String, dynamic> toJson() => {
        'aiMenuImport': aiMenuImport,
        'tableOrderingQr': tableOrderingQr,
        'liveOrderNotifications': liveOrderNotifications,
        'staffAndTables': staffAndTables,
        'advancedDeliveryMaps': advancedDeliveryMaps,
        'maxAdsPerMenu': maxAdsPerMenu,
        'allowedThemes': allowedThemes,
      };
}
