import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_api_availability/google_api_availability.dart';

enum GooglePlayServicesIssue {
  missing,
  outdated,
  disabled,
  updating,
  invalid,
  unknown,
}

/// Thrown when Google Play Services is not ready for Google Sign-In (Android).
class GooglePlayServicesNotAvailable implements Exception {
  const GooglePlayServicesNotAvailable(this.issue);

  final GooglePlayServicesIssue issue;
}

class GooglePlayServicesCheckResult {
  const GooglePlayServicesCheckResult._({required this.isReady, this.issue});

  const GooglePlayServicesCheckResult.ready() : this._(isReady: true);

  const GooglePlayServicesCheckResult.unavailable(GooglePlayServicesIssue issue)
      : this._(isReady: false, issue: issue);

  final bool isReady;
  final GooglePlayServicesIssue? issue;
}

class GooglePlayServicesChecker {
  Future<GooglePlayServicesCheckResult> check() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const GooglePlayServicesCheckResult.ready();
    }

    final availability = await GoogleApiAvailability.instance
        .checkGooglePlayServicesAvailability();

    if (availability == GooglePlayServicesAvailability.success) {
      return const GooglePlayServicesCheckResult.ready();
    }

    return GooglePlayServicesCheckResult.unavailable(
      _mapIssue(availability),
    );
  }

  /// Opens the native Google Play Services recovery flow when possible.
  Future<bool> tryResolve() async {
    if (kIsWeb || !Platform.isAndroid) return true;

    try {
      await GoogleApiAvailability.instance.makeGooglePlayServicesAvailable();
      final recheck = await check();
      return recheck.isReady;
    } catch (_) {
      return false;
    }
  }

  GooglePlayServicesIssue _mapIssue(GooglePlayServicesAvailability availability) {
    switch (availability) {
      case GooglePlayServicesAvailability.serviceMissing:
        return GooglePlayServicesIssue.missing;
      case GooglePlayServicesAvailability.serviceVersionUpdateRequired:
        return GooglePlayServicesIssue.outdated;
      case GooglePlayServicesAvailability.serviceDisabled:
        return GooglePlayServicesIssue.disabled;
      case GooglePlayServicesAvailability.serviceUpdating:
        return GooglePlayServicesIssue.updating;
      case GooglePlayServicesAvailability.serviceInvalid:
        return GooglePlayServicesIssue.invalid;
      default:
        return GooglePlayServicesIssue.unknown;
    }
  }
}
