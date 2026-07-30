import '../../../core/utils/json_parsers.dart';

class TableOrderItem {
  const TableOrderItem({this.name, this.quantity, this.price, this.total});

  final String? name;
  final double? quantity;
  final double? price;
  final double? total;

  factory TableOrderItem.fromJson(Map<String, dynamic> json) {
    final qty = parseDoubleSafe(json['quantity']);
    return TableOrderItem(
      name: json['name']?.toString(),
      quantity: qty != null && qty.isFinite && qty > 0 ? qty : null,
      price: parseDoubleSafe(json['price']),
      total: parseDoubleSafe(json['total']),
    );
  }
}

class TableOrderAction {
  const TableOrderAction({
    this.action,
    this.status,
    this.waiterName,
    this.actorRole,
    this.time,
    this.summaryEn,
    this.summaryAr,
  });

  final String? action;
  final String? status;
  final String? waiterName;
  final String? actorRole;
  final String? time;
  final String? summaryEn;
  final String? summaryAr;

  factory TableOrderAction.fromJson(Map<String, dynamic> json) {
    return TableOrderAction(
      action: json['action']?.toString(),
      status: json['status']?.toString(),
      waiterName: json['waiterName']?.toString(),
      actorRole: json['actorRole']?.toString(),
      time: json['time']?.toString(),
      summaryEn: json['summaryEn']?.toString(),
      summaryAr: json['summaryAr']?.toString(),
    );
  }
}

class TableOrderDetail {
  const TableOrderDetail({
    required this.id,
    required this.orderId,
    this.tableNumber,
    this.customerName,
    this.customerPhone,
    this.governorateNameAr,
    this.governorateNameEn,
    this.customerAddress,
    this.deliveryNotes,
    this.deliveryFee,
    this.totalPrice,
    this.itemsSubtotal,
    this.taxAmount,
    this.taxPercent,
    this.serviceAmount,
    this.servicePercent,
    this.items = const [],
    this.actions = const [],
    this.orderStatus,
    this.updatedAt,
  });

  final int id;
  final String orderId;
  final String? tableNumber;
  final String? customerName;
  final String? customerPhone;
  final String? governorateNameAr;
  final String? governorateNameEn;
  final String? customerAddress;
  final String? deliveryNotes;
  final double? deliveryFee;
  final double? totalPrice;
  final double? itemsSubtotal;
  final double? taxAmount;
  final double? taxPercent;
  final double? serviceAmount;
  final double? servicePercent;
  final List<TableOrderItem> items;
  final List<TableOrderAction> actions;
  final String? orderStatus;
  final String? updatedAt;

  factory TableOrderDetail.fromJson(Map<String, dynamic> json) {
    final order = json['order'] is Map
        ? Map<String, dynamic>.from(json['order'] as Map)
        : <String, dynamic>{};

    final itemsRaw =
        (json['items'] as List?) ?? (order['items'] as List?) ?? [];
    final actionsRaw = (json['actions'] as List?) ?? [];

    return TableOrderDetail(
      id: parseIntSafe(json['id']),
      orderId: json['orderId']?.toString() ?? '',
      tableNumber:
          json['tableNumber']?.toString() ?? order['tableNumber']?.toString(),
      customerName:
          json['customerName']?.toString() ?? order['customerName']?.toString(),
      customerPhone:
          json['customerPhone']?.toString() ??
          order['customerPhone']?.toString(),
      governorateNameAr:
          json['governorateNameAr']?.toString() ??
          order['governorateNameAr']?.toString(),
      governorateNameEn:
          json['governorateNameEn']?.toString() ??
          order['governorateNameEn']?.toString(),
      customerAddress:
          json['customerAddress']?.toString() ??
          order['customerAddress']?.toString(),
      deliveryNotes:
          json['orderNotes']?.toString() ??
          order['orderNotes']?.toString() ??
          json['deliveryNotes']?.toString() ??
          order['deliveryNotes']?.toString() ??
          json['notes']?.toString() ??
          order['notes']?.toString(),
      deliveryFee:
          parseDoubleSafe(json['deliveryFee']) ??
          parseDoubleSafe(order['deliveryFee']),
      totalPrice:
          parseDoubleSafe(json['totalPrice']) ??
          parseDoubleSafe(order['orderTotal']),
      itemsSubtotal:
          parseDoubleSafe(json['itemsSubtotal']) ??
          parseDoubleSafe(order['itemsSubtotal']),
      taxAmount:
          parseDoubleSafe(json['taxAmount']) ??
          parseDoubleSafe(order['taxAmount']),
      taxPercent:
          parseDoubleSafe(json['taxPercent']) ??
          parseDoubleSafe(order['taxPercent']),
      serviceAmount:
          parseDoubleSafe(json['serviceAmount']) ??
          parseDoubleSafe(order['serviceAmount']),
      servicePercent:
          parseDoubleSafe(json['servicePercent']) ??
          parseDoubleSafe(order['servicePercent']),
      items: itemsRaw
          .whereType<Map>()
          .map((e) => TableOrderItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      actions: actionsRaw
          .whereType<Map>()
          .map((e) => TableOrderAction.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      orderStatus: order['status']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }
}
