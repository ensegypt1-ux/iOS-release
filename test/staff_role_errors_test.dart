import 'package:flutter_test/flutter_test.dart';
import 'package:ens_owner_app/core/l10n/app_strings.dart';
import 'package:ens_owner_app/core/menu/staff_role_errors.dart';
import 'package:ens_owner_app/core/network/api_exception.dart';
import 'package:ens_owner_app/features/menus/data/staff_roles_repository.dart';

ApiException _upstream(String message, int status) =>
    ApiException(message: message, statusCode: status, errorType: message);

void main() {
  group('classifyStaffRoleError', () {
    test('recognizes the English upstream messages', () {
      expect(
        classifyStaffRoleError(
          _upstream(
            'Default roles cannot be edited or deleted. Duplicate the role to get an editable copy.',
            409,
          ),
        ),
        StaffRoleErrorKind.defaultRoleReadOnly,
      );
      expect(
        classifyStaffRoleError(
          _upstream(
            'Cannot delete a role that still has staff assigned to it',
            409,
          ),
        ),
        StaffRoleErrorKind.roleInUse,
      );
      expect(
        classifyStaffRoleError(
          _upstream('A role with this name already exists', 409),
        ),
        StaffRoleErrorKind.roleNameExists,
      );
      expect(
        classifyStaffRoleError(
          _upstream('One or more permissions are not recognized', 400),
        ),
        StaffRoleErrorKind.invalidPermission,
      );
      expect(
        classifyStaffRoleError(
          _upstream('Cannot remove the last role that has dashboard access', 409),
        ),
        StaffRoleErrorKind.lastDashboardAccessRole,
      );
    });

    test('recognizes the Arabic upstream messages', () {
      expect(
        classifyStaffRoleError(
          _upstream('لا يمكن حذف دور مرتبط بموظفين', 409),
        ),
        StaffRoleErrorKind.roleInUse,
      );
      expect(
        classifyStaffRoleError(_upstream('يوجد دور بهذا الاسم بالفعل', 409)),
        StaffRoleErrorKind.roleNameExists,
      );
    });

    test('falls back to unknown and keeps the upstream text', () {
      final error = _upstream('Failed to update role', 500);
      expect(classifyStaffRoleError(error), StaffRoleErrorKind.unknown);
      expect(
        staffRoleErrorMessage(error, AppStrings('en')),
        'Failed to update role',
      );
    });

    test('maps a known kind to a localized message', () {
      final error = _upstream(
        'Cannot delete a role that still has staff assigned to it',
        409,
      );
      expect(
        staffRoleErrorMessage(error, AppStrings('en')),
        AppStrings('en').t('roleErrorInUse'),
      );
      expect(
        staffRoleErrorMessage(error, AppStrings('ar')),
        AppStrings('ar').t('roleErrorInUse'),
      );
    });
  });

  group('StaffRole', () {
    test('parses nameEn and prefers it in English', () {
      final role = StaffRole.fromJson({
        'id': 3,
        'name': 'نادل',
        'nameEn': 'Waiter',
        'permissions': ['orders:view'],
        'isDefault': true,
        'staffCount': 2,
      });

      expect(role.displayName('en'), 'Waiter');
      expect(role.displayName('ar'), 'نادل');
      expect(role.isDefault, isTrue);
      expect(role.isInUse, isTrue);
    });

    test('falls back to the primary name when nameEn is blank', () {
      final role = StaffRole.fromJson({
        'id': 3,
        'name': 'نادل',
        'nameEn': '   ',
        'permissions': const [],
      });

      expect(role.nameEn, isNull);
      expect(role.displayName('en'), 'نادل');
    });
  });
}
