/// Mirrors web `AddStaffModal.tsx` validation rules.
const staffEmailPattern = r'^[^\s@]+@[^\s@]+\.[^\s@]+$';

class StaffFormValidationMessages {
  const StaffFormValidationMessages({
    required this.nameRequired,
    required this.nameMax,
    required this.emailRequired,
    required this.emailInvalid,
    required this.passwordRequired,
    required this.passwordMin,
    required this.passwordMax,
    required this.passwordMismatch,
    required this.confirmWithoutPassword,
    required this.confirmRequired,
    required this.menuIdsRequired,
  });

  final String nameRequired;
  final String nameMax;
  final String emailRequired;
  final String emailInvalid;
  final String passwordRequired;
  final String passwordMin;
  final String passwordMax;
  final String passwordMismatch;
  final String confirmWithoutPassword;
  final String confirmRequired;
  final String menuIdsRequired;
}

bool staffRoleRequiresEmailAccount(String role) {
  final normalized = role.trim().toLowerCase();
  return normalized == 'cashier' || normalized == 'casher';
}

/// Email is required for every staff member.
bool staffFormEmailRequired() => true;

/// Password is required when creating a staff member.
bool staffFormPasswordRequired({required bool isEdit}) => !isEdit;

bool staffRoleRequiresPasswordOnCreate(String role, {required bool isEdit}) {
  return staffFormPasswordRequired(isEdit: isEdit);
}

String? validateStaffName(String? value, StaffFormValidationMessages messages) {
  if (value == null || value.trim().isEmpty) return messages.nameRequired;
  if (value.trim().length > 255) return messages.nameMax;
  return null;
}

String? validateStaffEmail(
  String? value,
  StaffFormValidationMessages messages, {
  required bool required,
}) {
  if (value == null || value.trim().isEmpty) {
    return required ? messages.emailRequired : null;
  }
  if (!RegExp(staffEmailPattern).hasMatch(value.trim())) {
    return messages.emailInvalid;
  }
  return null;
}

String? validateStaffPassword(
  String? value,
  StaffFormValidationMessages messages, {
  required bool required,
}) {
  if (value == null || value.trim().isEmpty) {
    return required ? messages.passwordRequired : null;
  }
  final len = value.trim().length;
  if (len < 6) return messages.passwordMin;
  if (len > 128) return messages.passwordMax;
  return null;
}

/// Mirrors web confirmPassword rules (depends on live password value).
String? validateStaffConfirmPassword(
  String? password,
  String? confirm,
  StaffFormValidationMessages messages, {
  required bool passwordRequired,
}) {
  final p = password?.trim() ?? '';
  final c = confirm?.trim() ?? '';
  if (p.isEmpty && c.isEmpty) {
    return passwordRequired ? messages.confirmRequired : null;
  }
  if (p.isEmpty && c.isNotEmpty) return messages.confirmWithoutPassword;
  if (p.isNotEmpty && c != p) return messages.passwordMismatch;
  if (p.isNotEmpty && c.isEmpty) return messages.confirmRequired;
  return null;
}

/// Upstream rejects an empty grant set (`staffMenuGrantsRequired`), so the form
/// must block it locally instead of surfacing a raw 400.
String? validateStaffMenuIds(
  Iterable<int> menuIds,
  StaffFormValidationMessages messages,
) {
  final hasGrant = menuIds.any((id) => id > 0);
  return hasGrant ? null : messages.menuIdsRequired;
}

bool isStaffFormValid({
  required StaffFormValidationMessages messages,
  required int? roleId,
  required bool isEdit,
  required String name,
  required String email,
  required String password,
  required String confirmPassword,
  required Iterable<int> menuIds,
}) {
  final emailRequired = staffFormEmailRequired();
  final passwordRequired = staffFormPasswordRequired(isEdit: isEdit);

  return roleId != null &&
      validateStaffMenuIds(menuIds, messages) == null &&
      validateStaffName(name, messages) == null &&
      validateStaffEmail(email, messages, required: emailRequired) == null &&
      validateStaffPassword(password, messages, required: passwordRequired) ==
          null &&
      validateStaffConfirmPassword(
            password,
            confirmPassword,
            messages,
            passwordRequired: passwordRequired,
          ) ==
          null;
}
