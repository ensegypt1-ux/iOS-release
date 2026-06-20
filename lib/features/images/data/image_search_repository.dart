import 'package:dio/dio.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../shared/models/pexels_photo.dart';

class ImageSearchRepository {
  ImageSearchRepository(this._client);

  final OwnerApiClient _client;

  Future<PexelsSearchResponse> search({
    required String query,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/images/search',
        queryParameters: {
          'query': query.trim(),
          'page': page,
          'per_page': perPage,
        },
      );
      return PexelsSearchResponse.fromJson(response.data ?? {});
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['error'] == 'pexels_not_configured') {
        _client.throwApi(
          e,
          fallback: 'Image search is not configured',
        );
      }
      _client.throwApi(e, fallback: 'Image search failed');
    }
  }
}
