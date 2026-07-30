import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'firebase_messaging_service.dart';

/// Initializes Firebase and global crash/performance collection.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool initialized = false;

  static Future<void> initialize() async {
    if (initialized) return;

    try {
      await Firebase.initializeApp();
      initialized = true;
      FirebaseBootstrapCompat.isInitialized = true;
    } catch (error, stack) {
      initialized = false;
      FirebaseBootstrapCompat.isInitialized = false;
      if (kDebugMode) {
        debugPrint(
          '[FirebaseBootstrap] initializeApp failed '
          '(${error.runtimeType}). '
          'Firebase-dependent services will stay disabled. '
          'On iOS, add GoogleService-Info.plist to Runner. '
          'Stack: $stack',
        );
      } else if (kReleaseMode) {
        // Local/dev may omit Firebase config; release must not hide the failure.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'FirebaseBootstrap',
            context: ErrorDescription(
              'Firebase.initializeApp failed in release — '
              'push, analytics, and crashlytics will not run',
            ),
          ),
        );
      }
      return;
    }

    await FirebaseCrashlytics.instance
        .setCrashlyticsCollectionEnabled(!kDebugMode);

    FlutterError.onError = (details) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }
}
