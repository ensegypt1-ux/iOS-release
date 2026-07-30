import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk cache for Owner-app remote images (uploads, CDN, Pexels).
///
/// Do not store JWTs, API JSON, or authenticated private media here.
/// Cleared on logout so account switches never reuse prior-user image files.
class EnsImageCacheManager {
  EnsImageCacheManager._();

  static const String cacheKey = 'ensOwnerPublicImages';

  /// ~21 days stale; up to 350 objects (~100–200 MB typical for WebP thumbs/assets).
  static final CacheManager instance = CacheManager(
    Config(
      cacheKey,
      stalePeriod: const Duration(days: 21),
      maxNrOfCacheObjects: 350,
    ),
  );

  static Future<void> clear() => instance.emptyCache();
}
