import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Strips formatting and optional `tel:` prefix; keeps a single leading `+`.
String normalizePhoneForTel(String input) {
  var raw = input.trim();
  if (raw.isEmpty) return raw;

  final lower = raw.toLowerCase();
  if (lower.startsWith('tel:')) {
    raw = raw.substring(4).trim();
  }

  final hasLeadingPlus = raw.startsWith('+');
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';

  return hasLeadingPlus ? '+$digits' : digits;
}

Uri buildTelUri(String phone) {
  final normalized = normalizePhoneForTel(phone);
  return Uri(scheme: 'tel', path: normalized);
}

Uri contactUriFromString(String url) {
  final trimmed = url.trim();
  final lower = trimmed.toLowerCase();

  if (lower.startsWith('tel:')) {
    return buildTelUri(trimmed);
  }
  if (lower.startsWith('mailto:')) {
    return Uri(scheme: 'mailto', path: trimmed.substring(7).trim());
  }

  return Uri.parse(trimmed);
}

String _dialerUnavailableMessage(BuildContext context) {
  return Localizations.localeOf(context).languageCode == 'ar'
      ? 'تعذر فتح تطبيق الهاتف على هذا الجهاز.'
      : 'Unable to open the phone dialer on this device.';
}

String _linkLaunchFailedMessage(BuildContext context) {
  return Localizations.localeOf(context).languageCode == 'ar'
      ? 'تعذر فتح هذا الرابط.'
      : 'Unable to open this link.';
}

void _showLaunchFailureSnackBar(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

Future<bool> _launchUri(
  Uri uri, {
  BuildContext? context,
  String? unavailableMessage,
}) async {
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context != null && context.mounted) {
      _showLaunchFailureSnackBar(
        context,
        unavailableMessage ?? _linkLaunchFailedMessage(context),
      );
    }
    return launched;
  } on Exception {
    if (context != null && context.mounted) {
      _showLaunchFailureSnackBar(
        context,
        unavailableMessage ?? _linkLaunchFailedMessage(context),
      );
    }
    return false;
  }
}

/// Opens the dialer with [phone] prefilled (does not place a call).
Future<bool> launchPhoneCall(BuildContext context, String phone) async {
  final normalized = normalizePhoneForTel(phone);
  if (normalized.isEmpty) {
    _showLaunchFailureSnackBar(context, _dialerUnavailableMessage(context));
    return false;
  }

  return _launchUri(
    Uri(scheme: 'tel', path: normalized),
    context: context,
    unavailableMessage: _dialerUnavailableMessage(context),
  );
}

Future<bool> launchEmail(BuildContext context, String email) {
  final trimmed = email.trim();
  if (trimmed.isEmpty) {
    _showLaunchFailureSnackBar(context, _linkLaunchFailedMessage(context));
    return Future.value(false);
  }

  return _launchUri(
    Uri(scheme: 'mailto', path: trimmed),
    context: context,
  );
}

Future<bool> launchContactUrl(
  String url, {
  BuildContext? context,
}) {
  return _launchUri(contactUriFromString(url), context: context);
}
