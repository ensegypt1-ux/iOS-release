import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';
import '../network/owner_api_client.dart';
import '../routing/navigator_keys.dart';
import '../../shared/widgets/app_update_dialog.dart';
import 'app_version_info.dart';
import 'app_version_repository.dart';
import 'semver.dart';

/// Runs once per app process after auth bootstrap resolves.
/// Fail-open on network errors so offline users are never blocked.
class AppUpdateChecker {
  AppUpdateChecker(this._ref);

  final Ref _ref;

  static bool _ranThisProcess = false;
  static bool _dialogVisible = false;

  Future<void> runAfterBootstrap() async {
    if (_ranThisProcess) return;
    _ranThisProcess = true;

    try {
      final remote = await _ref.read(appVersionRepositoryProvider).fetch();
      final packageInfo = await PackageInfo.fromPlatform();
      final versionName = packageInfo.version.trim();
      if (versionName.isEmpty) return;

      final installed = FlutterAppVersion.fromPackageInfo(
        version: versionName,
        buildNumber: packageInfo.buildNumber,
      );

      final kind = resolveUpdateKind(installed: installed, remote: remote);
      if (kind == AppUpdateKind.none) return;

      final context = rootNavigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      if (_dialogVisible) return;

      final locale = _ref.read(localeProvider);
      final strings = AppStrings(locale);

      _dialogVisible = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final ctx = rootNavigatorKey.currentContext;
        if (ctx == null || !ctx.mounted) {
          _dialogVisible = false;
          return;
        }
        try {
          await showAppUpdateDialog(
            context: ctx,
            strings: strings,
            kind: kind,
            latestVersion: remote.latestVersion,
            releaseNotes: remote.releaseNotes,
            onUpdate: () => _openStore(remote.storeUrl),
          );
        } finally {
          _dialogVisible = false;
        }
      });
    } catch (_) {
      // Network timeout / gateway down / parse errors → continue normally.
    }
  }

  /// Resolves update kind using versionName then buildNumber.
  ///
  /// Remote strings may be `1.0.0+4` or plain `1.0.0` (build treated as `0`).
  static AppUpdateKind resolveUpdateKind({
    required FlutterAppVersion installed,
    required AppVersionInfo remote,
  }) {
    final minimum = FlutterAppVersion.parse(remote.minimumVersion);
    final latest = FlutterAppVersion.parse(remote.latestVersion);

    if (isFlutterAppVersionLess(installed, minimum)) {
      return AppUpdateKind.force;
    }
    if (isFlutterAppVersionLess(installed, latest)) {
      if (remote.forceUpdate) return AppUpdateKind.force;
      return AppUpdateKind.optional;
    }
    return AppUpdateKind.none;
  }

  Future<void> _openStore(String storeUrl) async {
    final uri = Uri.tryParse(storeUrl);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

final appUpdateCheckerProvider = Provider<AppUpdateChecker>((ref) {
  return AppUpdateChecker(ref);
});

void scheduleAppUpdateCheck(WidgetRef ref) {
  unawaited(ref.read(appUpdateCheckerProvider).runAfterBootstrap());
}
