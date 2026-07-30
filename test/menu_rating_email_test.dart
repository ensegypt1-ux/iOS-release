import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/features/menus/data/ratings_repository.dart';

void main() {
  group('MenuRating.fromJson', () {
    test('maps customerEmail when present', () {
      final rating = MenuRating.fromJson({
        'id': 1,
        'stars': 5,
        'customerName': 'Ada',
        'customerPhone': '0500000000',
        'customerEmail': 'ada@example.com',
      });
      expect(rating.customerEmail, 'ada@example.com');
      expect(rating.customerName, 'Ada');
      expect(rating.customerPhone, '0500000000');
    });

    test('treats blank email as unavailable null', () {
      final rating = MenuRating.fromJson({
        'id': 2,
        'stars': 4,
        'customerEmail': '   ',
      });
      expect(rating.customerEmail, isNull);
    });

    test('accepts snake_case customer_email fallback', () {
      final rating = MenuRating.fromJson({
        'id': 3,
        'stars': 3,
        'customer_email': 'snake@example.com',
      });
      expect(rating.customerEmail, 'snake@example.com');
    });
  });
}
