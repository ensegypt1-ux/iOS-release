import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../storage/device_id_storage.dart';
import '../routing/navigator_keys.dart';
import '../../features/notifications/data/push_notifications_repository.dart';
import 'notification_navigation.dart';

const _androidChannelId = 'ensmenu_owner_notifications';
const _androidChannelName = 'ENSMenu Owner Notifications';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class FirebaseMessagingService {
  FirebaseMessagingService({
    required this._repository,
    required this._deviceIdStorage,
  });

  final PushNotificationsRepository _repository;
  final DeviceIdStorage _deviceIdStorage;
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _lastRegisteredToken;
  bool _deviceRegisteredWithGateway = false;
  bool _subscribedToOwnersTopic = false;
  bool _topicSubscribeScheduled = false;

  static const _ownersTopic = 'owners';
  static const _topicSubscribeInitialDelay = Duration(seconds: 15);
  static const _topicSubscribeRetryDelay = Duration(seconds: 10);
  static const _topicSubscribeMaxAttempts = 3;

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

  Future<void> syncRegistrationForAuthenticatedUser() async {
    if (!_initialized) return;

    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;

      if (token != _lastRegisteredToken) {
        final deviceId = await _deviceIdStorage.getOrCreateDeviceId();
        await _repository.registerDevice(
          deviceId: deviceId,
          platform: Platform.isIOS ? 'ios' : 'android',
          fcmToken: token,
        );
        _lastRegisteredToken = token;
        _deviceRegisteredWithGateway = true;
      }
    } catch (_) {
      // Non-blocking: registration retries on next sync.
    }

    _scheduleOwnersTopicSubscription();
  }

  void _scheduleOwnersTopicSubscription() {
    if (_subscribedToOwnersTopic || _topicSubscribeScheduled) return;
    _topicSubscribeScheduled = true;
    unawaited(_subscribeToOwnersTopicWithRetry());
  }

  Future<void> _subscribeToOwnersTopicWithRetry() async {
    await Future<void>.delayed(_topicSubscribeInitialDelay);

    for (var attempt = 1; attempt <= _topicSubscribeMaxAttempts; attempt++) {
      if (_subscribedToOwnersTopic) return;

      try {
        await _messaging.subscribeToTopic(_ownersTopic);
        _subscribedToOwnersTopic = true;
        return;
      } on FirebaseException {
        // Retry below.
      } catch (_) {
        // Retry below.
      }

      if (attempt < _topicSubscribeMaxAttempts) {
        await Future<void>.delayed(_topicSubscribeRetryDelay);
      }
    }

    _topicSubscribeScheduled = false;
  }

  Future<void> unregisterCurrentDevice() async {
    if (!_initialized) return;

    final shouldDeactivateOnGateway = _deviceRegisteredWithGateway;

    try {
      if (_subscribedToOwnersTopic) {
        try {
          await _messaging.unsubscribeFromTopic(_ownersTopic);
          _subscribedToOwnersTopic = false;
        } on FirebaseException {
          // Non-blocking: logout continues.
        }
      }
      _topicSubscribeScheduled = false;

      if (shouldDeactivateOnGateway) {
        final deviceId = await _deviceIdStorage.getOrCreateDeviceId();
        await _repository.unregisterDevice(deviceId: deviceId);
      }

      _lastRegisteredToken = null;
      _deviceRegisteredWithGateway = false;

      if (shouldDeactivateOnGateway) {
        await _messaging.deleteToken();
      }
    } catch (_) {
      _lastRegisteredToken = null;
      _deviceRegisteredWithGateway = false;
    }
  }

  Future<void> _onTokenRefresh(String token) async {
    if (!_deviceRegisteredWithGateway) return;
    _lastRegisteredToken = null;
    await syncRegistrationForAuthenticatedUser();
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    if (!await _hasNotificationPermission()) {
      return;
    }

    await _showLocalNotificationFromMessage(message);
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
        _schedulePushNavigation(Map<String, dynamic>.from(decoded));
        return;
      }
    } catch (_) {
      // Fall back to treating payload as event name.
    }

    _schedulePushNavigation({'event': payload});
  }

  void _handleMessageOpened(RemoteMessage message) {
    _schedulePushNavigation(message.data);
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
