import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/ensmenu_notification.dart';
import 'public_menu_url.dart';

Future<void> openPublicMenuUrl(BuildContext context, String url) async {
  final launchUrl_ = ensureLaunchableMenuUrl(url);
  if (launchUrl_.isEmpty) return;
  final uri = Uri.parse(launchUrl_);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) {
      EnsmenuNotification.info(context, url);
    }
  }
}

Future<void> copyMenuLink(
  BuildContext context,
  String url,
  String successMessage,
) async {
  if (url.isEmpty) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    EnsmenuNotification.success(context, successMessage);
  }
}

Future<void> shareMenuLink(String url, {String? subject}) async {
  if (url.isEmpty) return;
  await SharePlus.instance.share(
    ShareParams(text: url, subject: subject),
  );
}
