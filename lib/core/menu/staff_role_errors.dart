import '../l10n/app_strings.dart';
import '../network/api_exception.dart';

/// Upstream `RoleServiceError` cases that the Owner app reacts to.
///
/// The Express staff-role endpoints answer with `{error, errorAr, errorEn}` and
/// no machine-readable code, so the kind is recovered from the status plus the
/// localized text (both languages, because the gateway forwards whichever the
/// request asked for).
enum StaffRoleErrorKind {
  defaultRoleReadOnly,
  roleInUse,
  roleNameExists,
  roleNameRequired,
  invalidPermission,
  lastDashboardAccessRole,
  roleNotFound,
  unknown,
}

const _markers = <StaffRoleErrorKind, List<String>>{
  StaffRoleErrorKind.defaultRoleReadOnly: [
    'default roles cannot be edited',
    'الأدوار الافتراضية',
  ],
  StaffRoleErrorKind.roleInUse: [
    'role that still has staff',
    'دور مرتبط بموظفين',
  ],
  StaffRoleErrorKind.roleNameExists: [
    'role with this name already exists',
    'يوجد دور بهذا الاسم',
  ],
  StaffRoleErrorKind.lastDashboardAccessRole: [
    'last role that has dashboard access',
    'آخر دور يملك صلاحية دخول',
  ],
  StaffRoleErrorKind.invalidPermission: [
    'permissions are not recognized',
    'صلاحية واحدة أو أكثر غير معروفة',
  ],
  StaffRoleErrorKind.roleNameRequired: ['role name is required', 'اسم الدور مطلوب'],
  StaffRoleErrorKind.roleNotFound: ['role not found', 'لم يُعثر على الدور'],
};

StaffRoleErrorKind classifyStaffRoleError(Object error) {
  final texts = <String>[];
  int? status;

  if (error is ApiException) {
    status = error.statusCode;
    texts.add(error.message);
    final type = error.errorType;
    if (type != null) texts.add(type);
  } else {
    texts.add(error.toString());
  }

  final haystack = texts.join(' ').toLowerCase();
  for (final entry in _markers.entries) {
    if (entry.value.any((marker) => haystack.contains(marker.toLowerCase()))) {
      return entry.key;
    }
  }

  if (status == 404) return StaffRoleErrorKind.roleNotFound;
  return StaffRoleErrorKind.unknown;
}

/// Localization key for [kind], or null when the raw upstream message is the
/// best thing to show.
String? staffRoleErrorStringKey(StaffRoleErrorKind kind) {
  return switch (kind) {
    StaffRoleErrorKind.defaultRoleReadOnly => 'roleErrorDefaultReadOnly',
    StaffRoleErrorKind.roleInUse => 'roleErrorInUse',
    StaffRoleErrorKind.roleNameExists => 'roleErrorNameExists',
    StaffRoleErrorKind.roleNameRequired => 'staffNameRequired',
    StaffRoleErrorKind.invalidPermission => 'roleErrorInvalidPermission',
    StaffRoleErrorKind.lastDashboardAccessRole =>
      'roleErrorLastDashboardAccess',
    StaffRoleErrorKind.roleNotFound => 'roleErrorNotFound',
    StaffRoleErrorKind.unknown => null,
  };
}

/// Localized message for a role write failure, falling back to the upstream
/// text when the failure is not one of the known role errors.
String staffRoleErrorMessage(Object error, AppStrings strings) {
  final key = staffRoleErrorStringKey(classifyStaffRoleError(error));
  if (key != null) return strings.t(key);
  return error is ApiException ? error.message : error.toString();
}
