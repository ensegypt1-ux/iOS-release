import 'package:flutter/material.dart';

import '../../../shared/models/menu_activity.dart';
import '../models/table_order_detail.dart';

/// Mirrors web `src/lib/tableOrders.ts` status helpers.

const orderActionConfirmed = 'TABLE_CALL_CONFIRMED';
const orderActionCancelled = 'TABLE_CALL_CANCELLED';
const orderActionPrepared = 'TABLE_CALL_PREPARED';
const orderActionDelivered = 'TABLE_CALL_DELIVERED';
const orderActionCompleted = 'TABLE_CALL_COMPLETED';

const _terminalStatuses = {'confirmed', 'cancelled', 'prepared', 'delivered'};

String resolveTableOrderStatus({
  List<Map<String, dynamic>>? actionDetails,
  String? orderStatus,
}) {
  final orderS = orderStatus?.trim().toLowerCase() ?? '';
  if (_terminalStatuses.contains(orderS)) return orderS;

  if (actionDetails == null || actionDetails.isEmpty) return 'pending';

  for (var i = actionDetails.length - 1; i >= 0; i--) {
    final s = actionDetails[i]['status']?.toString().trim().toLowerCase() ?? '';
    if (_terminalStatuses.contains(s)) return s;
  }

  final last = actionDetails.last['status']?.toString().trim().toLowerCase();
  return last?.isNotEmpty == true ? last! : 'pending';
}

String? resolveEntryTime(List<Map<String, dynamic>>? actionDetails) {
  if (actionDetails == null || actionDetails.isEmpty) return null;
  return actionDetails.last['time']?.toString();
}

({Color bg, Color fg}) orderStatusColors(String status) {
  switch (status) {
    case 'confirmed':
      return (bg: const Color(0xFFD1FAE5), fg: const Color(0xFF047857));
    case 'prepared':
      return (bg: const Color(0xFFE0F2FE), fg: const Color(0xFF0369A1));
    case 'delivered':
      return (bg: const Color(0xFFEDE9FE), fg: const Color(0xFF6D28D9));
    case 'cancelled':
      return (bg: const Color(0xFFFEE2E2), fg: const Color(0xFFB91C1C));
    default:
      return (bg: const Color(0xFFFEF3C7), fg: const Color(0xFFB45309));
  }
}

String orderStatusLabel(String status, String locale) {
  final isAr = locale == 'ar';
  return switch (status) {
    'confirmed' => isAr ? 'مؤكد' : 'Confirmed',
    'prepared' => isAr ? 'جاهز' : 'Prepared',
    'delivered' => isAr ? 'تم التسليم' : 'Delivered',
    'cancelled' => isAr ? 'ملغي' : 'Cancelled',
    'pending' => isAr ? 'قيد الانتظار' : 'Pending',
    _ => status,
  };
}

String resolveListEntryStatus({
  required List<Map<String, dynamic>> actionDetails,
  String? orderStatus,
}) {
  return resolveTableOrderStatus(
    actionDetails: actionDetails,
    orderStatus: orderStatus,
  );
}

int countOrdersToday(Iterable<String> createdAtValues) {
  final now = DateTime.now();
  var count = 0;
  for (final raw in createdAtValues) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) continue;
    final local = dt.toLocal();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      count++;
    }
  }
  return count;
}

String? deliveryGovernorateLabel({
  required String locale,
  String? governorateNameAr,
  String? governorateNameEn,
}) {
  final ar = governorateNameAr?.trim() ?? '';
  final en = governorateNameEn?.trim() ?? '';
  if (locale == 'ar') {
    if (ar.isNotEmpty) return ar;
    if (en.isNotEmpty) return en;
  } else {
    if (en.isNotEmpty) return en;
    if (ar.isNotEmpty) return ar;
  }
  return null;
}

String orderStatusFromAction(String action) {
  switch (action) {
    case orderActionConfirmed:
      return 'confirmed';
    case orderActionCancelled:
      return 'cancelled';
    case orderActionPrepared:
      return 'prepared';
    case orderActionDelivered:
      return 'delivered';
    case orderActionCompleted:
      return 'delivered';
    default:
      return 'pending';
  }
}

/// Table orders only allow `pending` → confirm/cancel, then a single
/// `Complete` action from `confirmed`/`prepared` (mirrors web `variant:"table"`).
bool isEditableOrderStatus(String status) {
  return status == 'pending' || status == 'confirmed' || status == 'prepared';
}

List<({String action, String labelKey})> tableOrderActionsForStatus(
  String status,
) {
  switch (status) {
    case 'pending':
      return const [
        (action: orderActionConfirmed, labelKey: 'onlineOrdersAccept'),
        (action: orderActionCancelled, labelKey: 'onlineOrdersReject'),
      ];
    case 'confirmed':
    case 'prepared':
      return const [
        (action: orderActionCompleted, labelKey: 'tableOrdersComplete'),
      ];
    default:
      return const [];
  }
}

MenuActivityEntry applyLocalEntryStatusUpdate(
  MenuActivityEntry entry,
  String status,
) {
  final now = DateTime.now().toUtc().toIso8601String();
  return MenuActivityEntry(
    id: entry.id,
    actionType: entry.actionType,
    title: entry.title,
    entityType: entry.entityType,
    entityName: entry.entityName,
    userName: entry.userName,
    createdAt: entry.createdAt,
    isUndated: entry.isUndated,
    orderId: entry.orderId,
    itemCount: entry.itemCount,
    totalPrice: entry.totalPrice,
    deliveryFee: entry.deliveryFee,
    itemsSubtotal: entry.itemsSubtotal,
    taxAmount: entry.taxAmount,
    serviceAmount: entry.serviceAmount,
    status: status,
    tableNumber: entry.tableNumber,
    customerName: entry.customerName,
    customerPhone: entry.customerPhone,
    customerAddress: entry.customerAddress,
    orderNotes: entry.orderNotes,
    governorateNameAr: entry.governorateNameAr,
    governorateNameEn: entry.governorateNameEn,
    itemsCount: entry.itemsCount,
    itemNames: entry.itemNames,
    actionDetails: [
      ...entry.actionDetails,
      {'status': status, 'time': now},
    ],
  );
}

int countPendingOrders(Iterable<MenuActivityEntry> entries) {
  var count = 0;
  for (final entry in entries) {
    final status = resolveListEntryStatus(
      actionDetails: entry.actionDetails,
      orderStatus: entry.status,
    );
    if (status == 'pending') count++;
  }
  return count;
}

List<({String action, String labelKey})> deliveryActionsForStatus(
  String status,
) {
  switch (status) {
    case 'pending':
      return const [
        (action: orderActionConfirmed, labelKey: 'onlineOrdersAccept'),
        (action: orderActionCancelled, labelKey: 'onlineOrdersReject'),
      ];
    case 'confirmed':
      return const [
        (action: orderActionPrepared, labelKey: 'onlineOrdersMarkPrepared'),
      ];
    case 'prepared':
      return const [
        (action: orderActionDelivered, labelKey: 'onlineOrdersMarkDelivered'),
      ];
    default:
      return const [];
  }
}

/// Mirrors web `isGuestOrderAction`.
bool isGuestOrderAction(TableOrderAction act) {
  final action = act.action?.trim().toUpperCase() ?? '';
  if (action == 'TABLE_CALL_CREATED') return true;
  return (act.actorRole?.trim().toLowerCase() ?? '') == 'guest';
}

/// Mirrors web `actionActorName` — staff/employee name, or customer for guest acts.
String? orderActionActorName(
  TableOrderAction act, {
  String? customerName,
}) {
  if (isGuestOrderAction(act)) {
    final fromOrder = customerName?.trim();
    if (fromOrder != null && fromOrder.isNotEmpty) return fromOrder;
  }
  final name = act.waiterName?.trim();
  if (name == null || name.isEmpty) return null;
  return name;
}
