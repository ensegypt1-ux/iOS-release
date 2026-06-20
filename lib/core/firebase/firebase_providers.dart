import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_analytics_service.dart';

final firebaseAnalyticsServiceProvider = Provider<FirebaseAnalyticsService>(
  (ref) => FirebaseAnalyticsService(),
);
