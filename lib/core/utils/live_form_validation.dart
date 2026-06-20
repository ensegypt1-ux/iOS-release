import 'package:flutter/foundation.dart';

/// Synchronous validity check used to enable/disable save buttons while the
/// user types. Mirrors the same validators attached to [FormField]s.
bool isFormFieldsValid(Iterable<String? Function()> validators) {
  for (final validator in validators) {
    if (validator() != null) return false;
  }
  return true;
}

void attachLiveFormListeners(
  List<Listenable> sources,
  VoidCallback onChanged,
) {
  for (final source in sources) {
    source.addListener(onChanged);
  }
}

void detachLiveFormListeners(
  List<Listenable> sources,
  VoidCallback onChanged,
) {
  for (final source in sources) {
    source.removeListener(onChanged);
  }
}
