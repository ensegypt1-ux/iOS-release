import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openPublicMenuUrl(BuildContext context, String url) async {
  if (url.isEmpty) return;
  final uri = Uri.parse(url);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }
}

Future<void> copyMenuLink(BuildContext context, String url, String successMessage) async {
  if (url.isEmpty) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(successMessage)),
    );
  }
}

Future<void> shareMenuLink(String url, {String? subject}) async {
  if (url.isEmpty) return;
  await SharePlus.instance.share(
    ShareParams(text: url, subject: subject),
  );
}
