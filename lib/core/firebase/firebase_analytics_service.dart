import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

import 'firebase_bootstrap.dart';

/// Thin wrapper around Firebase Analytics for core owner-app events only.
class FirebaseAnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  bool get _enabled => FirebaseBootstrap.initialized;

  NavigatorObserver get routeObserver => _FirebaseRouteObserver(this);

  Future<void> setUserId(String userId) async {
    if (!_enabled) return;
    final id = userId.trim();
    if (id.isEmpty) return;
    await _analytics.setUserId(id: id);
    await FirebaseCrashlytics.instance.setUserIdentifier(id);
  }

  Future<void> clearUserId() async {
    if (!_enabled) return;
    await _analytics.setUserId(id: null);
    await FirebaseCrashlytics.instance.setUserIdentifier('');
  }

  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    if (!_enabled) return;
    await _analytics.logScreenView(
      screenName: screenName,
      screenClass: screenClass ?? screenName,
    );
  }

  Future<void> logLogin({required String method}) async {
    if (!_enabled) return;
    await _analytics.logLogin(loginMethod: method);
  }

  Future<void> logSignUp({required String method}) async {
    if (!_enabled) return;
    await _analytics.logSignUp(signUpMethod: method);
  }

  Future<void> logLogout() async {
    if (!_enabled) return;
    await _analytics.logEvent(name: 'logout');
  }

  Future<void> logMenuCreated() async {
    if (!_enabled) return;
    await _analytics.logEvent(name: 'menu_created');
  }

  Future<void> logSubscriptionViewed() async {
    if (!_enabled) return;
    await _analytics.logEvent(name: 'subscription_viewed');
  }
}

class _FirebaseRouteObserver extends NavigatorObserver {
  _FirebaseRouteObserver(this._analytics);

  final FirebaseAnalyticsService _analytics;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _track(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) _track(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute != null) _track(previousRoute);
  }

  void _track(Route<dynamic> route) {
    final name = route.settings.name;
    if (name == null || name.isEmpty || name == '/') return;
    _analytics.logScreenView(screenName: _screenNameForRoute(name));
  }

  String _screenNameForRoute(String routeName) {
    return routeName
        .replaceAll(RegExp(r'^/'), '')
        .replaceAll('/', '_')
        .replaceAll(':', '')
        .replaceAll('-', '_');
  }
}
