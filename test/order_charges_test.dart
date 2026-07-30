import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/features/menus/models/table_order_detail.dart';
import 'package:ens_owner_app/features/menus/utils/order_charges.dart';

void main() {
  group('formatOrderQuantity', () {
    test('preserves fractional quantities', () {
      expect(formatOrderQuantity(0.5), '0.5');
      expect(formatOrderQuantity(1.25), '1.25');
    });

    test('formats whole numbers without decimals', () {
      expect(formatOrderQuantity(1), '1');
      expect(formatOrderQuantity(2.0), '2');
    });

    test('falls back to 1 when missing', () {
      expect(formatOrderQuantity(null), '1');
      expect(formatOrderQuantity(0), '1');
    });
  });

  group('formatOrderMoney', () {
    test('uses two decimal places', () {
      expect(formatOrderMoney(330.5, currencySuffix: 'EGP'), '330.50 EGP');
      expect(formatOrderMoney(25, currencySuffix: 'EGP'), '25.00 EGP');
    });
  });

  group('resolveOrderCharges', () {
    test('adds delivery fee to stored items total like web', () {
      final charges = resolveOrderCharges(
        storedTotal: 330.5,
        deliveryFee: 25,
        items: const [TableOrderItem(name: 'Mozza', quantity: 1, total: 330.5)],
      );
      expect(charges.itemsSubtotal, 330.5);
      expect(charges.deliveryFee, 25);
      expect(charges.grandTotal, 355.5);
    });

    test('parses decimal quantity on items', () {
      final item = TableOrderItem.fromJson({
        'name': 'Banana',
        'quantity': 0.5,
        'price': 661,
        'total': 330.5,
      });
      expect(item.quantity, 0.5);
      expect(item.total, 330.5);
    });
  });
}
