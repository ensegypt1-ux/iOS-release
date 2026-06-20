import 'package:ens_owner_app/features/profile/utils/contact_url_launcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizePhoneForTel', () {
    test('strips tel prefix and formatting', () {
      expect(
        normalizePhoneForTel('tel:+20 155 384 1793'),
        '+201553841793',
      );
      expect(normalizePhoneForTel('+971 58 655 1491'), '+971586551491');
      expect(normalizePhoneForTel('tel:+201500800050'), '+201500800050');
    });

    test('returns empty for invalid input', () {
      expect(normalizePhoneForTel(''), '');
      expect(normalizePhoneForTel('tel:'), '');
      expect(normalizePhoneForTel('---'), '');
    });
  });

  group('buildTelUri', () {
    test('builds tel scheme uri with normalized path', () {
      final uri = buildTelUri('+201553841793');
      expect(uri.scheme, 'tel');
      expect(uri.path, '+201553841793');
      expect(uri.toString(), 'tel:+201553841793');
    });

    test('normalizes before building', () {
      final uri = buildTelUri('tel:+20 150 080 0050');
      expect(uri.path, '+201500800050');
    });
  });

  group('contactUriFromString', () {
    test('parses mailto without string concatenation at call site', () {
      final uri = contactUriFromString('mailto:info@ensmenu.com');
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'info@ensmenu.com');
    });
  });
}
