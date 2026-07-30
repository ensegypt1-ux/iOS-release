import '../../../core/utils/json_parsers.dart';

class MenuActivityEntry {
  const MenuActivityEntry({
    required this.id,
    required this.actionType,
    required this.title,
    required this.entityType,
    this.entityName,
    this.userName,
    this.createdAt = '',
    this.isUndated = false,
    this.orderId,
    this.itemCount = 0,
    this.totalPrice,
    this.deliveryFee,
    this.itemsSubtotal,
    this.taxAmount,
    this.serviceAmount,
    this.status,
    this.tableNumber,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
    this.orderNotes,
    this.governorateNameAr,
    this.governorateNameEn,
    this.itemsCount = 0,
    this.itemNames = const [],
    this.actionDetails = const [],
    this.menuId,
    this.menuSlug,
    this.menuNameAr,
    this.menuNameEn,
    this.menuLogo,
  });

  final String id;
  final String actionType;
  final String title;
  final String entityType;
  final String? entityName;
  final String? userName;
  final String createdAt;
  final bool isUndated;
  final String? orderId;
  final int itemCount;
  final double? totalPrice;
  final double? deliveryFee;
  final double? itemsSubtotal;
  final double? taxAmount;
  final double? serviceAmount;
  final String? status;
  final String? tableNumber;
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;
  final String? orderNotes;
  final String? governorateNameAr;
  final String? governorateNameEn;
  final int itemsCount;
  final List<String> itemNames;
  final List<Map<String, dynamic>> actionDetails;

  /// Only present on the account-wide list (`dashboard/orders`), which mixes
  /// menus; per-menu responses leave these null.
  final int? menuId;
  final String? menuSlug;
  final String? menuNameAr;
  final String? menuNameEn;
  final String? menuLogo;

  int get numericId => int.tryParse(id) ?? 0;

  /// Label for the owning menu, or null when the row came from a per-menu list.
  String? menuNameFor(String locale) {
    final preferred = locale == 'ar' ? menuNameAr : menuNameEn;
    final fallback = locale == 'ar' ? menuNameEn : menuNameAr;
    for (final candidate in [preferred, fallback, menuSlug]) {
      final value = candidate?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return menuId != null ? '#$menuId' : null;
  }

  bool get isTableOrder =>
      entityType == 'order' ||
      orderId != null ||
      actionType.contains('TABLE_CALL');

  factory MenuActivityEntry.fromJson(
    Map<String, dynamic> json, {
    String locale = 'en',
  }) {
    // MenuAuditLog row from GET /audit-logs
    if (json['action'] != null &&
        (json.containsKey('summaryAr') ||
            json.containsKey('summaryEn') ||
            json.containsKey('targetType'))) {
      return _fromAuditRow(json, locale: locale);
    }

    if (json['lastAction'] != null ||
        json['orderId'] != null ||
        json['actionDetails'] != null) {
      return _fromOrderRow(json);
    }

    return MenuActivityEntry(
      id: json['id']?.toString() ?? '',
      actionType: _normalizeAuditAction(json['actionType']?.toString() ?? ''),
      title:
          json['title']?.toString() ??
          json['entityName']?.toString() ??
          json['actionType']?.toString() ??
          '',
      entityType: json['entityType']?.toString() ?? '',
      entityName: json['entityName']?.toString(),
      userName: json['userName']?.toString() ?? json['actorName']?.toString(),
      createdAt:
          json['createdAt']?.toString() ?? json['updatedAt']?.toString() ?? '',
      isUndated: json['isUndated'] == true,
      orderId: json['orderId']?.toString(),
      itemCount: parseIntSafe(json['itemCount']),
      totalPrice: parseDoubleSafe(json['totalPrice']),
      status: json['status']?.toString(),
      menuId: _menuId(json),
      menuSlug: json['menuSlug']?.toString(),
      menuNameAr: json['menuNameAr']?.toString(),
      menuNameEn: json['menuNameEn']?.toString(),
      menuLogo: json['menuLogo']?.toString(),
    );
  }

  static int? _menuId(Map<String, dynamic> json) {
    final value = int.tryParse(json['menuId']?.toString() ?? '') ?? 0;
    return value > 0 ? value : null;
  }

  static String _normalizeAuditAction(String action) {
    final a = action.trim().toUpperCase();
    if (a == 'MENU_SETTINGS_UPDATED') return 'SETTINGS_UPDATED';
    if (a == 'MENU_BULK_IMPORT') return 'MENU_IMPORTED';
    return a;
  }

  static String? _entityNameFromSummary(String summary) {
    final parts = summary.split(RegExp(r':\s*'));
    if (parts.length < 2) return null;
    final name = parts.sublist(1).join(': ').trim();
    return name.isEmpty ? null : name;
  }

  /// Maps Express `MenuAuditLog` rows to the shared activity entry model.
  static MenuActivityEntry _fromAuditRow(
    Map<String, dynamic> json, {
    required String locale,
  }) {
    final summaryAr = json['summaryAr']?.toString().trim() ?? '';
    final summaryEn = json['summaryEn']?.toString().trim() ?? '';
    final title = locale == 'ar'
        ? (summaryAr.isNotEmpty ? summaryAr : summaryEn)
        : (summaryEn.isNotEmpty ? summaryEn : summaryAr);
    final actionType = _normalizeAuditAction(json['action']?.toString() ?? '');
    final createdAt = normalizeActivityDateTime(json['createdAt']);
    final id = json['id']?.toString() ?? '';

    return MenuActivityEntry(
      id: id.isEmpty ? '' : (id.startsWith('audit-') ? id : 'audit-$id'),
      actionType: actionType,
      title: title.isNotEmpty ? title : actionType,
      entityType: json['targetType']?.toString() ?? '',
      entityName: _entityNameFromSummary(title),
      userName: json['actorName']?.toString().trim().isNotEmpty == true
          ? json['actorName']!.toString().trim()
          : null,
      createdAt: createdAt,
      isUndated: createdAt.isEmpty,
    );
  }

  static MenuActivityEntry _fromOrderRow(Map<String, dynamic> json) {
    final lastAction = json['lastAction']?.toString() ?? '';
    final orderId = json['orderId']?.toString() ?? '';
    final customerName = json['customerName']?.toString();
    final items = json['items'] as List? ?? [];
    final totalPrice = parseDoubleSafe(json['totalPrice']);
    final actionDetailsRaw = json['actionDetails'] as List? ?? [];
    final order = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : null;

    final detailsMaps = <Map<String, dynamic>>[];
    String? actorName;
    String? time;
    for (final detail in actionDetailsRaw) {
      if (detail is! Map) continue;
      final map = Map<String, dynamic>.from(detail);
      detailsMaps.add(map);
      actorName ??= map['waiterName']?.toString();
      time ??= map['time']?.toString();
    }

    final tableNumber =
        json['tableNumber']?.toString() ?? order?['tableNumber']?.toString();

    final customerPhone =
        json['customerPhone']?.toString() ??
        order?['customerPhone']?.toString();
    final customerAddress =
        json['customerAddress']?.toString() ??
        order?['customerAddress']?.toString();
    final orderNotes =
        json['orderNotes']?.toString() ?? order?['orderNotes']?.toString();
    final governorateNameAr =
        json['governorateNameAr']?.toString() ??
        order?['governorateNameAr']?.toString();
    final governorateNameEn =
        json['governorateNameEn']?.toString() ??
        order?['governorateNameEn']?.toString();

    final itemNames = items
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e)['name']?.toString() ?? '')
        .where((n) => n.trim().isNotEmpty)
        .toList();

    final titleParts = <String>[];
    if (orderId.isNotEmpty) titleParts.add('#$orderId');
    if (customerName != null && customerName.trim().isNotEmpty) {
      titleParts.add(customerName.trim());
    } else if (lastAction.isNotEmpty) {
      titleParts.add(lastAction.replaceAll('_', ' '));
    }

    return MenuActivityEntry(
      id: json['id']?.toString() ?? '',
      actionType: lastAction,
      title: titleParts.isEmpty ? '—' : titleParts.join(' · '),
      entityType: 'order',
      entityName: customerName,
      userName: actorName,
      createdAt: time ?? json['updatedAt']?.toString() ?? '',
      orderId: orderId,
      itemCount: items.length,
      totalPrice: totalPrice ?? parseDoubleSafe(order?['orderTotal']),
      deliveryFee:
          parseDoubleSafe(json['deliveryFee']) ??
          parseDoubleSafe(order?['deliveryFee']),
      itemsSubtotal:
          parseDoubleSafe(json['itemsSubtotal']) ??
          parseDoubleSafe(order?['itemsSubtotal']),
      taxAmount:
          parseDoubleSafe(json['taxAmount']) ??
          parseDoubleSafe(order?['taxAmount']),
      serviceAmount:
          parseDoubleSafe(json['serviceAmount']) ??
          parseDoubleSafe(order?['serviceAmount']),
      status: order?['status']?.toString(),
      tableNumber: tableNumber,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      orderNotes: orderNotes,
      governorateNameAr: governorateNameAr,
      governorateNameEn: governorateNameEn,
      itemsCount: items.length,
      itemNames: itemNames,
      actionDetails: detailsMaps,
      menuId: _menuId(json),
      menuSlug: json['menuSlug']?.toString(),
      menuNameAr: json['menuNameAr']?.toString(),
      menuNameEn: json['menuNameEn']?.toString(),
      menuLogo: json['menuLogo']?.toString(),
    );
  }
}

class MenuActivityPage {
  const MenuActivityPage({
    required this.entries,
    required this.totalPages,
    required this.page,
    this.total = 0,
  });

  final List<MenuActivityEntry> entries;
  final int totalPages;
  final int page;
  final int total;

  factory MenuActivityPage.fromJson(
    Map<String, dynamic> json, {
    String locale = 'en',
  }) {
    final list = (json['entries'] as List? ?? json['calls'] as List? ?? [])
        .whereType<Map>()
        .map(
          (e) => MenuActivityEntry.fromJson(
            Map<String, dynamic>.from(e),
            locale: locale,
          ),
        )
        .toList();
    return MenuActivityPage(
      entries: list,
      totalPages: parseIntSafe(json['totalPages'], 1),
      page: parseIntSafe(json['page'], 1),
      total: parseIntSafe(json['total'], list.length),
    );
  }
}
