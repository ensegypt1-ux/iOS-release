import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Allowed: A-Z, a-z, 0-9, spaces, and `. , - _ & ' " ( ) / +`
final RegExp englishFieldPattern =
    RegExp(r'''^[A-Za-z0-9 .,\-_&'"()/+]*$''');

final RegExp _arabicCharPattern = RegExp(r'[\u0600-\u06FF]');

bool containsArabicText(String value) => _arabicCharPattern.hasMatch(value);

bool isValidEnglishFieldContent(String value) {
  if (value.isEmpty) return true;
  if (containsArabicText(value)) return false;
  return englishFieldPattern.hasMatch(value);
}

String? validateEnglishField(
  String? value, {
  bool required = false,
  required String invalidMessage,
  String? requiredMessage,
}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return required ? requiredMessage : null;
  }
  if (!isValidEnglishFieldContent(trimmed)) return invalidMessage;
  return null;
}

FormFieldValidator<String> composeEnglishFieldValidator({
  required String invalidMessage,
  String? requiredMessage,
  bool required = false,
  FormFieldValidator<String>? additional,
}) {
  return (value) {
    final englishError = validateEnglishField(
      value,
      required: required,
      invalidMessage: invalidMessage,
      requiredMessage: requiredMessage,
    );
    if (englishError != null) return englishError;
    return additional?.call(value);
  };
}

/// Blocks Arabic and disallowed characters while typing/pasting.
class EnglishFieldInputFormatter extends TextInputFormatter {
  const EnglishFieldInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    if (isValidEnglishFieldContent(text)) return newValue;
    return oldValue;
  }
}

List<TextInputFormatter> englishFieldFormatters([
  List<TextInputFormatter>? extra,
]) {
  return [
    ...?extra,
    const EnglishFieldInputFormatter(),
  ];
}

/// True when any value contains disallowed (e.g. Arabic) characters.
bool hasInvalidEnglishFieldValues(Iterable<String> values) {
  for (final value in values) {
    if (!isValidEnglishFieldContent(value)) return true;
  }
  return false;
}
