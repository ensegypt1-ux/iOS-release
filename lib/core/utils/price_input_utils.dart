import 'package:flutter/services.dart';

/// Mirrors web `input type="number" step="0.01"` — digits and one decimal sep.
class DecimalPriceInputFormatter extends TextInputFormatter {
  const DecimalPriceInputFormatter();

  static final RegExp _completePattern = RegExp(r'^\d+([.,]\d+)?$');
  static final RegExp _inProgressPattern = RegExp(r'^\d+[.,]?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    if (!RegExp(r'^[0-9.,]*$').hasMatch(text)) {
      return oldValue;
    }

    final normalized = text.replaceAll(',', '.');
    if ('.'.allMatches(normalized).length > 1) {
      return oldValue;
    }

    if (!_inProgressPattern.hasMatch(text)) {
      return oldValue;
    }

    return newValue;
  }

  /// Parses user input to a finite price, or `null` when empty / incomplete.
  static double? parse(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!_completePattern.hasMatch(trimmed)) return null;
    final value = double.tryParse(trimmed.replaceAll(',', '.'));
    if (value == null || !value.isFinite) return null;
    return value;
  }

  static bool isInProgress(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    return _inProgressPattern.hasMatch(trimmed) &&
        !_completePattern.hasMatch(trimmed);
  }

  static bool isInvalidComplete(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || isInProgress(trimmed)) return false;
    return parse(trimmed) == null;
  }

  static String displayValue(double? price) {
    if (price == null) return '';
    if (price == price.roundToDouble()) {
      return price.toInt().toString();
    }
    return price.toString();
  }
}
