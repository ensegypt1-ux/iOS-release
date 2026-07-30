import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../routing/navigator_keys.dart';
import '../../features/notifications/data/push_notifications_repository.dart';
import 'notification_navigation.dart';

const _androidChannelId = 'ensmenu_owner_notifications';
const _androidChannelName = 'ENSMenu Owner Notifications';

/// Called for every owner push the app sees while it can run Dart code.
/// [fromTap] separates tray interaction from foreground receipt.
typedef PushDataHandler = void Function(
  Map<String, dynamic> data, {
  required bool fromTap,
});

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class FirebaseMessagingService {
  FirebaseMessagingService({required this._repository});

  final PushNotificationsRepository _repository;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _lastRegisteredToken;
  bool _registrationPending = false;
  int _registrationAttempt = 0;
  Timer? _registrationRetryTimer;

  /// Set by the realtime layer so notifications can refresh order data.
  PushDataHandler? onPushData;

  static const _registrationRetryDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 20),
    Duration(seconds: 60),
  ];

  Future<void> initialize() async {
    if (_initialized || kIsWeb || !FirebaseBootstrapCompat.isInitialized) {
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _configureLocalNotifications();
    await _requestPermissions();

    if (Platform.isIOS) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpened);
    _messaging.onTokenRefresh.listen(_onTokenRefresh);

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _notifyPushData(initial.data, fromTap: true);
      _schedulePushNavigation(initial.data);
    }

    _initialized = true;
  }

  Future<void> _configureLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleLocalNotificationTap(response.payload);
      },
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: 'ENSMenu owner push notifications',
          importance: Importance.high,
        ),
      );
    }
  }

  Future<void> _requestPermissions() async {
    if (Platform.isIOS) {
      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return;
    }

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
      }
    }
  }

  Future<bool> _hasNotificationPermission() async {
    if (Platform.isIOS) {
      final settings = await _messaging.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    }

    if (Platform.isAndroid) {
      final status = await Permission.notification.status;
      return status.isGranted;
    }

    return true;
  }

  /// Registers the device token with Express (`Users.fcmToken`) through the
  /// gateway. Safe to call repeatedly: the same token is posted only once.
  ///
  /// Token retrieval intentionally does not wait for notification permission —
  /// on Android 13+ a token exists before the user answers the prompt, and the
  /// backend must be able to target the device as soon as permission lands.
  Future<void> syncRegistrationForAuthenticatedUser() async {
    if (!_initialized) return;

    _registrationRetryTimer?.cancel();
    _registrationRetryTimer = null;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) {
        // iOS may not have an APNs token yet; retry on resume or rotation.
        _registrationPending = true;
        _scheduleRegistrationRetry();
        return;
      }

      if (token == _lastRegisteredToken) {
        _registrationPending = false;
        return;
      }

      await _repository.registerFcmToken(fcmToken: token);
      _lastRegisteredToken = token;
      _registrationPending = false;
      _registrationAttempt = 0;
    } catch (_) {
      _registrationPending = true;
      _scheduleRegistrationRetry();
    }
  }

  void _scheduleRegistrationRetry() {
    if (_registrationAttempt >= _registrationRetryDelays.length) return;
    final delay = _registrationRetryDelays[_registrationAttempt];
    _registrationAttempt++;
    _registrationRetryTimer?.cancel();
    _registrationRetryTimer = Timer(delay, () {
      unawaited(syncRegistrationForAuthenticatedUser());
    });
  }

  /// Retries a failed registration when the app returns to the foreground.
  Future<void> retryRegistrationIfPending() async {
    if (!_registrationPending) return;
    _registrationAttempt = 0;
    await syncRegistrationForAuthenticatedUser();
  }

  /// Logout cleanup. Express exposes no token-removal endpoint, so the only
  /// way to stop delivery for the previous account is to drop the device token
  /// locally; the backend prunes it on the next failed send.
  Future<void> unregisterCurrentDevice() async {
    _registrationRetryTimer?.cancel();
    _registrationRetryTimer = null;
    _registrationPending = false;
    _registrationAttempt = 0;

    final hadToken = _lastRegisteredToken != null;
    _lastRegisteredToken = null;

    if (!_initialized || !hadToken) return;

    try {
      await _messaging.deleteToken();
    } catch (_) {
      // Non-blocking: logout must continue.
    }
  }

  Future<void> _onTokenRefresh(String token) async {
    if (_lastRegisteredToken == null && !_registrationPending) {
      // No authenticated registration to rotate.
      return;
    }
    _lastRegisteredToken = null;
    _registrationAttempt = 0;
    await syncRegistrationForAuthenticatedUser();
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    _notifyPushData(message.data, fromTap: false);

    if (!await _hasNotificationPermission()) {
      return;
    }

    await _showLocalNotificationFromMessage(message);
  }

  void _notifyPushData(Map<String, dynamic> data, {required bool fromTap}) {
    if (data.isEmpty) return;
    try {
      onPushData?.call(data, fromTap: fromTap);
    } catch (_) {
      // Never let refresh wiring break notification handling.
    }
  }

  Future<void> _showLocalNotificationFromMessage(RemoteMessage message) async {
    final title = _resolveTitle(message);
    final body = _resolveBody(message);
    if (title.isEmpty && body.isEmpty) return;

    final payload = _encodeNotificationPayload(message.data);

    await _localNotifications.show(
      id: message.hashCode,
      title: title.isNotEmpty ? title : 'ENSMenu',
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannelId,
          _androidChannelName,
          channelDescription: 'ENSMenu owner push notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: payload,
    );
  }

  String _resolveTitle(RemoteMessage message) {
    return message.notification?.title?.trim() ??
        message.data['title']?.toString().trim() ??
        '';
  }

  String _resolveBody(RemoteMessage message) {
    return message.notification?.body?.trim() ??
        message.data['body']?.toString().trim() ??
        '';
  }

  String _encodeNotificationPayload(Map<String, dynamic> data) {
    if (data.isEmpty) return '';
    return jsonEncode(data);
  }

  void _handleLocalNotificationTap(String? payload) {
    if (payload == null || payload.isEmpty) return;

    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        final data = Map<String, dynamic>.from(decoded);
        _notifyPushData(data, fromTap: true);
        _schedulePushNavigation(data);
        return;
      }
    } catch (_) {
      // Fall back to treating payload as event name.
    }

    _schedulePushNavigation({'event': payload});
  }

  void _handleMessageOpened(RemoteMessage message) {
    _notifyPushData(message.data, fromTap: true);
    _schedulePushNavigation(message.data);
  }

  void dispose() {
    _registrationRetryTimer?.cancel();
    _registrationRetryTimer = null;
    onPushData = null;
  }

  void _schedulePushNavigation(Map<String, dynamic> data, {int attempt = 0}) {
    if (rootNavigatorKey.currentContext != null) {
      navigateFromPushData(data);
      return;
    }

    if (attempt >= 20) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _schedulePushNavigation(data, attempt: attempt + 1);
    });
  }
}

/// Avoids importing [firebase_bootstrap.dart] into the background isolate entrypoint.
abstract final class FirebaseBootstrapCompat {
  static bool isInitialized = false;
}
