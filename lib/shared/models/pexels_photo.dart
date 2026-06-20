class PexelsPhotoSrc {
  const PexelsPhotoSrc({
    required this.original,
    required this.large2x,
    required this.large,
    required this.medium,
    required this.small,
    required this.portrait,
    required this.landscape,
    required this.tiny,
  });

  final String original;
  final String large2x;
  final String large;
  final String medium;
  final String small;
  final String portrait;
  final String landscape;
  final String tiny;

  factory PexelsPhotoSrc.fromJson(Map<String, dynamic> json) {
    return PexelsPhotoSrc(
      original: json['original']?.toString() ?? '',
      large2x: json['large2x']?.toString() ?? '',
      large: json['large']?.toString() ?? '',
      medium: json['medium']?.toString() ?? '',
      small: json['small']?.toString() ?? '',
      portrait: json['portrait']?.toString() ?? '',
      landscape: json['landscape']?.toString() ?? '',
      tiny: json['tiny']?.toString() ?? '',
    );
  }
}

class PexelsPhoto {
  const PexelsPhoto({
    required this.id,
    required this.photographer,
    required this.alt,
    required this.src,
  });

  final int id;
  final String photographer;
  final String alt;
  final PexelsPhotoSrc src;

  factory PexelsPhoto.fromJson(Map<String, dynamic> json) {
    return PexelsPhoto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      photographer: json['photographer']?.toString() ?? '',
      alt: json['alt']?.toString() ?? '',
      src: PexelsPhotoSrc.fromJson(
        Map<String, dynamic>.from(json['src'] as Map? ?? {}),
      ),
    );
  }

  /// Same priority as web `getPexelsPhotoUrl`.
  String get displayUrl {
    if (src.medium.isNotEmpty) return src.medium;
    if (src.large.isNotEmpty) return src.large;
    if (src.large2x.isNotEmpty) return src.large2x;
    return src.original;
  }
}

class PexelsSearchResponse {
  const PexelsSearchResponse({
    required this.photos,
    required this.page,
    required this.perPage,
    required this.totalResults,
  });

  final List<PexelsPhoto> photos;
  final int page;
  final int perPage;
  final int totalResults;

  factory PexelsSearchResponse.fromJson(Map<String, dynamic> json) {
    return PexelsSearchResponse(
      photos: (json['photos'] as List? ?? [])
          .whereType<Map>()
          .map((e) => PexelsPhoto.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      page: (json['page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 15,
      totalResults: (json['total_results'] as num?)?.toInt() ?? 0,
    );
  }
}
