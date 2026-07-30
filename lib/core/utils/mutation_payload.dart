import 'package:collection/collection.dart';

/// Normalizes mutation maps so form snapshots compare stably:
/// - trim strings; treat empty string as absent
/// - drop null / empty values
/// - sort map keys
Object? normalizeMutationValue(Object? value) {
  if (value == null) return null;
  if (value is String) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
  if (value is num || value is bool) return value;
  if (value is List) {
    return [
      for (final item in value) normalizeMutationValue(item),
    ].where((e) => e != null).toList();
  }
  if (value is Map) {
    return normalizeMutationMap(
      value.map((key, v) => MapEntry(key.toString(), v)),
    );
  }
  return value;
}

Map<String, dynamic> normalizeMutationMap(Map<String, dynamic> input) {
  final out = <String, dynamic>{};
  final keys = input.keys.toList()..sort();
  for (final key in keys) {
    final normalized = normalizeMutationValue(input[key]);
    if (normalized == null) continue;
    if (normalized is Map && normalized.isEmpty) continue;
    if (normalized is List && normalized.isEmpty) {
      // Keep empty lists — sizes/variants clearing is a real change vs absent.
      out[key] = normalized;
      continue;
    }
    out[key] = normalized;
  }
  return out;
}

/// True when [current] matches [original] after normalization.
bool mutationPayloadEquals(
  Map<String, dynamic>? current,
  Map<String, dynamic>? original,
) {
  if (identical(current, original)) return true;
  if (current == null || original == null) return false;
  return const DeepCollectionEquality().equals(
    normalizeMutationMap(current),
    normalizeMutationMap(original),
  );
}
