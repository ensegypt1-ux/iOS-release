import 'package:flutter_test/flutter_test.dart';
import 'package:ens_owner_app/core/menu/staff_form_validation.dart';
import 'package:ens_owner_app/features/menus/data/staff_repository.dart';

const _messages = StaffFormValidationMessages(
  nameRequired: 'name required',
  nameMax: 'name too long',
  emailRequired: 'email required',
  emailInvalid: 'email invalid',
  passwordRequired: 'password required',
  passwordMin: 'password min',
  passwordMax: 'password max',
  passwordMismatch: 'password mismatch',
  confirmWithoutPassword: 'confirm without password',
  confirmRequired: 'confirm required',
  menuIdsRequired: 'pick at least one menu',
);

void main() {
  group('buildStaffPayload', () {
    test('always sends menuIds sorted and de-duplicated', () {
      final payload = buildStaffPayload(
        name: ' Sara ',
        isActive: true,
        roleId: 7,
        menuIds: [9, 3, 9, 0, -2],
      );

      expect(payload['menuIds'], [3, 9]);
      expect(payload['name'], 'Sara');
      expect(payload['roleId'], 7);
    });

    test('sends an empty grant list rather than omitting the field', () {
      final payload = buildStaffPayload(
        name: 'Sara',
        isActive: true,
        roleId: 7,
        menuIds: const [],
      );

      expect(payload.containsKey('menuIds'), isTrue);
      expect(payload['menuIds'], isEmpty);
    });

    test('omits roleId, email and password when unset or blank', () {
      final payload = buildStaffPayload(
        name: 'Sara',
        isActive: false,
        roleId: null,
        menuIds: const [4],
        email: '  ',
        password: '',
      );

      expect(payload.containsKey('roleId'), isFalse);
      expect(payload.containsKey('email'), isFalse);
      expect(payload.containsKey('password'), isFalse);
      expect(payload['isActive'], isFalse);
    });
  });

  group('MenuStaffMember.fromJson', () {
    test('parses menuIds grants and ignores invalid entries', () {
      final member = MenuStaffMember.fromJson({
        'id': 12,
        'menuId': 4,
        'name': 'Sara',
        'isActive': true,
        'menuIds': [4, '7', 0, null],
      });

      expect(member.menuIds, [4, 7]);
      expect(member.menuId, 4);
    });

    test('falls back to an empty grant list when the field is absent', () {
      final member = MenuStaffMember.fromJson({
        'id': 12,
        'menuId': 4,
        'name': 'Sara',
        'isActive': true,
      });

      expect(member.menuIds, isEmpty);
    });
  });

  group('staff form validation', () {
    test('rejects an empty grant selection', () {
      expect(
        validateStaffMenuIds(const [], _messages),
        'pick at least one menu',
      );
      expect(validateStaffMenuIds(const [0], _messages), isNotNull);
      expect(validateStaffMenuIds(const [5], _messages), isNull);
    });

    test('isStaffFormValid requires at least one granted menu', () {
      bool validWith(List<int> menuIds) => isStaffFormValid(
        messages: _messages,
        roleId: 3,
        isEdit: false,
        name: 'Sara',
        email: 'sara@example.com',
        password: 'secret1',
        confirmPassword: 'secret1',
        menuIds: menuIds,
      );

      expect(validWith(const []), isFalse);
      expect(validWith(const [2]), isTrue);
    });
  });
}
