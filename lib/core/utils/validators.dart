/// Mirrors web Yup schemas in ens-menu-main.
library;

export 'english_field_validation.dart';

final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{8,15}$');
final RegExp _slugRegex = RegExp(r'^[a-z0-9-]+$');
final RegExp _resetPasswordRegex =
    RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)');

String? validateEmail(String? value, {required String requiredMsg, required String invalidMsg}) {
  if (value == null || value.trim().isEmpty) return requiredMsg;
  if (!_emailRegex.hasMatch(value.trim())) return invalidMsg;
  return null;
}

String? validatePassword(String? value, {required String requiredMsg, required String minMsg}) {
  if (value == null || value.isEmpty) return requiredMsg;
  if (value.length < 8) return minMsg;
  return null;
}

String? validateResetPassword(String? value, {required String requiredMsg, required String minMsg, required String patternMsg}) {
  final base = validatePassword(value, requiredMsg: requiredMsg, minMsg: minMsg);
  if (base != null) return base;
  if (!_resetPasswordRegex.hasMatch(value!)) return patternMsg;
  return null;
}

String? validatePhone(String? value, {required String requiredMsg, required String invalidMsg}) {
  if (value == null || value.trim().isEmpty) return requiredMsg;
  if (!_phoneRegex.hasMatch(value.trim())) return invalidMsg;
  return null;
}

String? validateRequired(String? value, String message) {
  if (value == null || value.trim().isEmpty) return message;
  return null;
}

String? validateSlug(String? value, {required String requiredMsg, required String minMsg, required String invalidMsg}) {
  if (value == null || value.trim().isEmpty) return requiredMsg;
  if (value.length < 3) return minMsg;
  if (!_slugRegex.hasMatch(value)) return invalidMsg;
  return null;
}

String normalizeSlugInput(String input) {
  return input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '-').replaceAll(RegExp(r'-+'), '-');
}
