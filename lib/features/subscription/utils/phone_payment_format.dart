import 'dart:convert';

/// Mirrors web `formatPhoneForPaymentGateway` in ens-menu-main.
String formatPhoneForPaymentGateway(String raw) {
  var t = raw.trim().replaceAll(RegExp(r'\s+'), '');
  if (t.isEmpty) return '';

  // Egyptian local: 01xxxxxxxxx → +20...
  if (RegExp(r'^0[1-9]\d{8,9}$').hasMatch(t)) {
    return '+20${t.substring(1)}';
  }
  if (RegExp(r'^20\d{9,10}$').hasMatch(t)) {
    return '+$t';
  }

  if (!t.startsWith('+')) {
    t = '+${t.replaceFirst(RegExp(r'^00+'), '')}';
  }

  if (RegExp(r'^\+[0-9]{8,15}$').hasMatch(t)) {
    return t;
  }

  return raw.trim().replaceAll(RegExp(r'\s+'), '');
}

/// EasyKash expects a valid email; phone-only owners get a stable placeholder.
String paymentEmailForGateway({
  required String? email,
  required int userId,
  String? phone,
}) {
  final trimmed = (email ?? '').trim();
  if (trimmed.contains('@') && trimmed.length > 3) return trimmed;

  final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isNotEmpty) return 'mobile+$digits@ensmenu.com';

  return 'owner+$userId@ensmenu.com';
}

String? parseOrderIdFromCustomerReference(String? customerReference) {
  if (customerReference == null || customerReference.trim().isEmpty) {
    return null;
  }
  try {
    final parsed = customerReference.trim();
    if (parsed.startsWith('{')) {
      final map = jsonDecode(parsed) as Map<String, dynamic>;
      final orderId = map['orderId']?.toString();
      if (orderId != null && orderId.isNotEmpty) return orderId;
    }
    return parsed;
  } catch (_) {
    return null;
  }
}
