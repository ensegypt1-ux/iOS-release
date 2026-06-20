class MenuAnalyticsSummary {
  const MenuAnalyticsSummary({
    required this.totalViews,
    required this.viewsToday,
    required this.viewsThisWeek,
    this.totalOrders,
    this.conversionRate,
    this.revenueToday,
    this.revenueThisWeek,
    this.revenueThisMonth,
    this.averageOrderValue,
    this.currency,
  });

  final int totalViews;
  final int viewsToday;
  final int viewsThisWeek;
  final int? totalOrders;
  final num? conversionRate;
  final num? revenueToday;
  final num? revenueThisWeek;
  final num? revenueThisMonth;
  final num? averageOrderValue;
  final String? currency;

  factory MenuAnalyticsSummary.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsSummary(
      totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
      viewsToday: (json['viewsToday'] as num?)?.toInt() ?? 0,
      viewsThisWeek: (json['viewsThisWeek'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt(),
      conversionRate: json['conversionRate'] as num?,
      revenueToday: json['revenueToday'] as num?,
      revenueThisWeek: json['revenueThisWeek'] as num?,
      revenueThisMonth: json['revenueThisMonth'] as num?,
      averageOrderValue: json['averageOrderValue'] as num?,
      currency: json['currency']?.toString(),
    );
  }
}

class MenuAnalyticsComparison {
  const MenuAnalyticsComparison({
    required this.viewsChangePercent,
    required this.ordersChangePercent,
    required this.revenueChangePercent,
  });

  final num viewsChangePercent;
  final num ordersChangePercent;
  final num revenueChangePercent;

  factory MenuAnalyticsComparison.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsComparison(
      viewsChangePercent: json['viewsChangePercent'] as num? ?? 0,
      ordersChangePercent: json['ordersChangePercent'] as num? ?? 0,
      revenueChangePercent: json['revenueChangePercent'] as num? ?? 0,
    );
  }
}

class MenuAnalyticsTopItem {
  const MenuAnalyticsTopItem({
    required this.id,
    required this.views,
    this.name,
    this.nameAr,
    this.nameEn,
  });

  final int id;
  final int views;
  final String? name;
  final String? nameAr;
  final String? nameEn;

  factory MenuAnalyticsTopItem.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsTopItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      views: (json['views'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString(),
      nameAr: json['nameAr']?.toString(),
      nameEn: json['nameEn']?.toString(),
    );
  }
}

class MenuAnalyticsViewsPoint {
  const MenuAnalyticsViewsPoint({required this.date, required this.count});

  final String date;
  final int count;

  factory MenuAnalyticsViewsPoint.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsViewsPoint(
      date: json['date']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class MenuAnalyticsRevenuePoint {
  const MenuAnalyticsRevenuePoint({required this.date, required this.amount});

  final String date;
  final num amount;

  factory MenuAnalyticsRevenuePoint.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsRevenuePoint(
      date: json['date']?.toString() ?? '',
      amount: json['amount'] as num? ?? 0,
    );
  }
}

class MenuAnalyticsRankedItem {
  const MenuAnalyticsRankedItem({
    required this.id,
    required this.label,
    required this.count,
  });

  final Object id;
  final String label;
  final int count;
}

class MenuAnalyticsResponse {
  const MenuAnalyticsResponse({
    required this.summary,
    required this.topVisitedItems,
    required this.viewsOverTime,
    this.isDemoData = false,
    this.period = '7d',
    this.comparison,
    this.revenueOverTime = const [],
    this.peakHours = const [],
    this.topTables = const [],
    this.topCategories = const [],
    this.viewToOrderGap = const [],
    this.deadItems = const [],
    this.orderStatusBreakdown = const [],
    this.staffPerformance = const [],
    this.topOrderedItems = const [],
    this.adMetrics,
  });

  final bool isDemoData;
  final String period;
  final MenuAnalyticsSummary summary;
  final MenuAnalyticsComparison? comparison;
  final List<MenuAnalyticsTopItem> topVisitedItems;
  final List<MenuAnalyticsViewsPoint> viewsOverTime;
  final List<MenuAnalyticsRevenuePoint> revenueOverTime;
  final List<Map<String, dynamic>> peakHours;
  final List<Map<String, dynamic>> topTables;
  final List<Map<String, dynamic>> topCategories;
  final List<Map<String, dynamic>> viewToOrderGap;
  final List<Map<String, dynamic>> deadItems;
  final List<Map<String, dynamic>> orderStatusBreakdown;
  final List<Map<String, dynamic>> staffPerformance;
  final List<Map<String, dynamic>> topOrderedItems;
  final Map<String, dynamic>? adMetrics;

  factory MenuAnalyticsResponse.fromJson(Map<String, dynamic> json) {
    return MenuAnalyticsResponse(
      isDemoData: json['_isDemoData'] == true,
      period: json['period']?.toString() ?? '7d',
      summary: MenuAnalyticsSummary.fromJson(
        Map<String, dynamic>.from(json['summary'] as Map? ?? {}),
      ),
      comparison: json['comparison'] is Map
          ? MenuAnalyticsComparison.fromJson(
              Map<String, dynamic>.from(json['comparison'] as Map),
            )
          : null,
      topVisitedItems: (json['topVisitedItems'] as List? ?? [])
          .whereType<Map>()
          .map((e) => MenuAnalyticsTopItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      viewsOverTime: (json['viewsOverTime'] as List? ?? [])
          .whereType<Map>()
          .map((e) => MenuAnalyticsViewsPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      revenueOverTime: (json['revenueOverTime'] as List? ?? [])
          .whereType<Map>()
          .map((e) => MenuAnalyticsRevenuePoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      peakHours: _mapList(json['peakHours']),
      topTables: _mapList(json['topTables']),
      topCategories: _mapList(json['topCategories']),
      viewToOrderGap: _mapList(json['viewToOrderGap']),
      deadItems: _mapList(json['deadItems']),
      orderStatusBreakdown: _mapList(json['orderStatusBreakdown']),
      staffPerformance: _mapList(json['staffPerformance']),
      topOrderedItems: _mapList(json['topOrderedItems']),
      adMetrics: json['adMetrics'] is Map
          ? Map<String, dynamic>.from(json['adMetrics'] as Map)
          : null,
    );
  }

  static List<Map<String, dynamic>> _mapList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static MenuAnalyticsResponse empty({String period = '7d', String currency = 'SAR'}) {
    return MenuAnalyticsResponse(
      period: period,
      summary: MenuAnalyticsSummary(
        totalViews: 0,
        viewsToday: 0,
        viewsThisWeek: 0,
        totalOrders: 0,
        conversionRate: 0,
        revenueToday: 0,
        revenueThisWeek: 0,
        revenueThisMonth: 0,
        averageOrderValue: 0,
        currency: currency,
      ),
      comparison: const MenuAnalyticsComparison(
        viewsChangePercent: 0,
        ordersChangePercent: 0,
        revenueChangePercent: 0,
      ),
      topVisitedItems: const [],
      viewsOverTime: const [],
    );
  }
}
