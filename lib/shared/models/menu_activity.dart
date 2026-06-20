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

  int get numericId => int.tryParse(id) ?? 0;

  bool get isTableOrder =>
      entityType == 'order' ||
      orderId != null ||
      actionType.contains('TABLE_CALL');

  factory MenuActivityEntry.fromJson(Map<String, dynamic> json) {
    if (json['lastAction'] != null ||
        json['orderId'] != null ||
        json['actionDetails'] != null) {
      return _fromOrderRow(json);
    }

    return MenuActivityEntry(
      id: json['id']?.toString() ?? '',
      actionType: json['actionType']?.toString() ?? '',
      title: json['title']?.toString() ??
          json['entityName']?.toString() ??
          json['actionType']?.toString() ??
          '',
      entityType: json['entityType']?.toString() ?? '',
      entityName: json['entityName']?.toString(),
      userName: json['userName']?.toString(),
      createdAt: json['createdAt']?.toString() ??
          json['updatedAt']?.toString() ??
          '',
      isUndated: json['isUndated'] == true,
      orderId: json['orderId']?.toString(),
      itemCount: parseIntSafe(json['itemCount']),
      totalPrice: parseDoubleSafe(json['totalPrice']),
      status: json['status']?.toString(),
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

    final tableNumber = json['tableNumber']?.toString() ??
        order?['tableNumber']?.toString();

    final customerPhone = json['customerPhone']?.toString() ??
        order?['customerPhone']?.toString();
    final customerAddress = json['customerAddress']?.toString() ??
        order?['customerAddress']?.toString();
    final orderNotes = json['orderNotes']?.toString() ??
        order?['orderNotes']?.toString();
    final governorateNameAr = json['governorateNameAr']?.toString() ??
        order?['governorateNameAr']?.toString();
    final governorateNameEn = json['governorateNameEn']?.toString() ??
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

  factory MenuActivityPage.fromJson(Map<String, dynamic> json) {
    final list = (json['entries'] as List? ?? json['calls'] as List? ?? [])
        .whereType<Map>()
        .map((e) => MenuActivityEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return MenuActivityPage(
      entries: list,
      totalPages: parseIntSafe(json['totalPages'], 1),
      page: parseIntSafe(json['page'], 1),
      total: parseIntSafe(json['total'], list.length),
    );
  }
}
