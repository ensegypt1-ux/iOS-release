import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../../core/utils/json_parsers.dart';

/// Mirrors backend `Ratings` row returned by `GET /owner/menus/:menuId/ratings`.
class MenuRating {
  const MenuRating({
    required this.id,
    required this.stars,
    this.comment,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.createdAt,
  });

  final int id;
  final int stars;
  final String? comment;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? createdAt;

  factory MenuRating.fromJson(Map<String, dynamic> json) {
    return MenuRating(
      id: parseIntSafe(json['id']),
      stars: parseIntSafe(json['stars']),
      comment: _optionalTrimmed(json['comment']),
      customerName: _optionalTrimmed(json['customerName']),
      customerPhone: _optionalTrimmed(json['customerPhone']),
      customerEmail: _optionalTrimmed(
        json['customerEmail'] ?? json['customer_email'],
      ),
      createdAt: json['createdAt']?.toString(),
    );
  }
}

String? _optionalTrimmed(Object? value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

class RatingsSummary {
  const RatingsSummary({this.total = 0, this.average = 0});

  final int total;
  final double average;

  factory RatingsSummary.fromJson(Map<String, dynamic> json) {
    return RatingsSummary(
      total: parseIntSafe(json['total']),
      average: parseDoubleSafe(json['average']) ?? 0,
    );
  }
}

class RatingsPage {
  const RatingsPage({
    required this.ratings,
    required this.summary,
    required this.page,
    required this.totalPages,
  });

  final List<MenuRating> ratings;
  final RatingsSummary summary;
  final int page;
  final int totalPages;
}

class RatingsRepository {
  RatingsRepository(this._client);

  final OwnerApiClient _client;

  Future<RatingsPage> fetchRatings({
    required int menuId,
    int page = 1,
    int limit = 20,
    String? query,
  }) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/owner/menus/$menuId/ratings',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (query != null && query.isNotEmpty) 'q': query,
        },
      );
      final data = response.data?['data'] as Map? ?? const {};
      final ratingsRaw = data['ratings'] as List? ?? const [];
      final pagination = Map<String, dynamic>.from(
        data['pagination'] as Map? ?? const {},
      );
      return RatingsPage(
        ratings: ratingsRaw
            .whereType<Map>()
            .map((e) => MenuRating.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        summary: RatingsSummary.fromJson(
          Map<String, dynamic>.from(data['summary'] as Map? ?? const {}),
        ),
        page: parseIntSafe(pagination['page'], 1),
        totalPages: parseIntSafe(pagination['totalPages'], 1),
      );
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load ratings');
    }
  }
}

final ratingsRepositoryProvider = Provider<RatingsRepository>((ref) {
  return RatingsRepository(ref.watch(apiClientProvider));
});
