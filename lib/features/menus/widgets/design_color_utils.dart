import 'package:flutter/material.dart';

Color? parseHexColor(String? hex) {
  if (hex == null || hex.trim().isEmpty) return null;
  final normalized = formatStoredColorToHex(hex);
  var value = normalized.replaceFirst('#', '');
  if (value.length == 3) {
    value = value.split('').map((c) => '$c$c').join();
  }
  if (value.length != 6) return null;
  return Color(int.parse('FF$value', radix: 16));
}

/// Normalizes API / user input to `#RRGGBB` (uppercase).
String formatStoredColorToHex(String? value, {String fallback = '#7C3AED'}) {
  if (value == null || value.trim().isEmpty) return fallback;
  final trimmed = value.trim();

  if (trimmed.startsWith('#')) {
    return _normalizeHexDigits(trimmed, fallback: fallback);
  }

  final asInt = int.tryParse(trimmed);
  if (asInt != null) {
    final rgb = asInt & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  return _normalizeHexDigits('#$trimmed', fallback: fallback);
}

String normalizeHexInput(String raw) {
  return formatStoredColorToHex(raw, fallback: '');
}

bool isValidHexColor(String? value) {
  if (value == null || value.trim().isEmpty) return false;
  return parseHexColor(value) != null;
}

String? validateHexColor(String? value, {required String invalidMessage}) {
  if (value == null || value.trim().isEmpty) return invalidMessage;
  return isValidHexColor(value) ? null : invalidMessage;
}

String _normalizeHexDigits(String withHash, {required String fallback}) {
  var digits = withHash.substring(1).replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
  if (digits.isEmpty) return fallback;

  if (digits.length == 3) {
    digits = digits.split('').map((c) => '$c$c').join();
  } else if (digits.length > 6) {
    digits = digits.substring(0, 6);
  } else if (digits.length < 6) {
    return fallback;
  }

  return '#${digits.toUpperCase()}';
}

LinearGradient gradientFromHex(List<String> colors) {
  final start = parseHexColor(colors.isNotEmpty ? colors[0] : null) ??
      AppColorsFallback.primary;
  final end = parseHexColor(colors.length > 1 ? colors[1] : colors.first) ??
      start;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [start, end],
  );
}

/// Avoid importing theme in pure utils — fallback only.
abstract final class AppColorsFallback {
  static const Color primary = Color(0xFF7C3AED);
}
