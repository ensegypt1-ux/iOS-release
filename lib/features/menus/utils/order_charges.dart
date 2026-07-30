import '../../../shared/models/menu_activity.dart';
import '../models/table_order_detail.dart';

/// Mirrors web `resolveOrderCharges` in `menuOrderCharges.ts`.
class OrderChargesBreakdown {
  const OrderChargesBreakdown({
    required this.itemsSubtotal,
    required this.taxAmount,
    required this.taxPercent,
    required this.serviceAmount,
    required this.servicePercent,
    required this.deliveryFee,
    required this.grandTotal,
    required this.hasExtraCharges,
  });

  final double itemsSubtotal;
  final double taxAmount;
  final double? taxPercent;
  final double serviceAmount;
  final double? servicePercent;
  final double deliveryFee;
  final double grandTotal;
  final bool hasExtraCharges;
}

double roundOrderMoney(num n) => (n * 100).round() / 100;

double sumOrderItemLines(Iterable<TableOrderItem> items) {
  var sum = 0.0;
  for (final item in items) {
    if (item.total != null && item.total!.isFinite) {
      sum += item.total!;
      continue;
    }
    final unit = item.price ?? 0;
    final qty = (item.quantity != null && item.quantity! > 0)
        ? item.quantity!
        : 1;
    sum += unit * qty;
  }
  return roundOrderMoney(sum);
}

OrderChargesBreakdown resolveOrderCharges({
  List<TableOrderItem> items = const [],
  double? storedItemsSubtotal,
  double? storedTaxAmount,
  double? storedServiceAmount,
  double? storedTaxPercent,
  double? storedServicePercent,
  double? storedTotal,
  double? deliveryFee,
}) {
  final itemsSubtotal =
      storedItemsSubtotal != null && storedItemsSubtotal.isFinite
      ? roundOrderMoney(storedItemsSubtotal)
      : sumOrderItemLines(items);

  final hasStoredTax = storedTaxAmount != null && storedTaxAmount.isFinite;
  final hasStoredService =
      storedServiceAmount != null && storedServiceAmount.isFinite;

  final taxAmount = hasStoredTax ? roundOrderMoney(storedTaxAmount) : 0.0;
  final serviceAmount = hasStoredService
      ? roundOrderMoney(storedServiceAmount)
      : 0.0;

  final fee = deliveryFee != null && deliveryFee.isFinite && deliveryFee > 0
      ? deliveryFee.toDouble()
      : 0.0;

  final computedTotal = roundOrderMoney(
    itemsSubtotal + taxAmount + serviceAmount + fee,
  );

  final stored = storedTotal != null && storedTotal.isFinite
      ? storedTotal.toDouble()
      : null;

  final double grandTotal;
  if (stored != null && taxAmount == 0 && serviceAmount == 0) {
    grandTotal = roundOrderMoney(stored + fee);
  } else if (stored != null && (stored + fee - computedTotal).abs() < 0.05) {
    grandTotal = roundOrderMoney(stored + fee);
  } else {
    grandTotal = computedTotal;
  }

  return OrderChargesBreakdown(
    itemsSubtotal: itemsSubtotal,
    taxAmount: taxAmount,
    taxPercent: hasStoredTax ? storedTaxPercent : null,
    serviceAmount: serviceAmount,
    servicePercent: hasStoredService ? storedServicePercent : null,
    deliveryFee: fee,
    grandTotal: grandTotal,
    hasExtraCharges: taxAmount > 0 || serviceAmount > 0 || fee > 0,
  );
}

OrderChargesBreakdown resolveChargesForDetail(TableOrderDetail detail) {
  return resolveOrderCharges(
    items: detail.items,
    storedItemsSubtotal: detail.itemsSubtotal,
    storedTaxAmount: detail.taxAmount,
    storedServiceAmount: detail.serviceAmount,
    storedTaxPercent: detail.taxPercent,
    storedServicePercent: detail.servicePercent,
    storedTotal: detail.totalPrice,
    deliveryFee: detail.deliveryFee,
  );
}

OrderChargesBreakdown resolveChargesForActivityEntry(MenuActivityEntry entry) {
  return resolveOrderCharges(
    storedItemsSubtotal: entry.itemsSubtotal,
    storedTaxAmount: entry.taxAmount,
    storedServiceAmount: entry.serviceAmount,
    storedTotal: entry.totalPrice,
    deliveryFee: entry.deliveryFee,
  );
}

/// Owner money display — 2 decimal places to match web dashboard.
String formatOrderMoney(num? value, {String currencySuffix = ''}) {
  if (value == null || !value.isFinite) return '—';
  final amount = roundOrderMoney(value).toStringAsFixed(2);
  final suffix = currencySuffix.trim();
  if (suffix.isEmpty) return amount;
  return '$amount $suffix';
}

/// Preserves fractional quantities; falls back to 1 when missing/invalid.
String formatOrderQuantity(num? quantity) {
  final q = quantity;
  if (q == null || !q.isFinite || q <= 0) return '1';
  if ((q - q.round()).abs() < 1e-9) return '${q.round()}';
  var s = q.toStringAsFixed(3);
  while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
    s = s.substring(0, s.length - 1);
  }
  return s;
}
