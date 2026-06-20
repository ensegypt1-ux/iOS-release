class MenuModel {
  const MenuModel({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.uuid,
    this.logo,
    this.descriptionAr,
    this.descriptionEn,
    this.currency = 'SAR',
    this.isActive = true,
    this.theme,
    this.createdAt,
    this.updatedAt,
    this.socialFacebook,
    this.socialInstagram,
    this.socialTwitter,
    this.socialWhatsapp,
    this.addressAr,
    this.addressEn,
    this.phone,
    this.workingHours,
  });

  final int id;
  final String? uuid;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? descriptionAr;
  final String? descriptionEn;
  final String? logo;
  final String currency;
  final bool isActive;
  final String? theme;
  final String? createdAt;
  final String? updatedAt;
  final String? socialFacebook;
  final String? socialInstagram;
  final String? socialTwitter;
  final String? socialWhatsapp;
  final String? addressAr;
  final String? addressEn;
  final String? phone;
  final Map<String, dynamic>? workingHours;

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  MenuModel copyWith({bool? isActive, String? logo}) {
    return MenuModel(
      id: id,
      uuid: uuid,
      slug: slug,
      nameAr: nameAr,
      nameEn: nameEn,
      descriptionAr: descriptionAr,
      descriptionEn: descriptionEn,
      logo: logo ?? this.logo,
      currency: currency,
      isActive: isActive ?? this.isActive,
      theme: theme,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: (json['id'] as num).toInt(),
      uuid: json['uuid']?.toString(),
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? '',
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      logo: json['logo']?.toString(),
      currency: json['currency']?.toString() ?? 'SAR',
      isActive: json['isActive'] != false,
      theme: json['theme']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
      socialFacebook: json['socialFacebook']?.toString(),
      socialInstagram: json['socialInstagram']?.toString(),
      socialTwitter: json['socialTwitter']?.toString(),
      socialWhatsapp: json['socialWhatsapp']?.toString(),
      addressAr: json['addressAr']?.toString(),
      addressEn: json['addressEn']?.toString(),
      phone: json['phone']?.toString(),
      workingHours: json['workingHours'] is Map
          ? Map<String, dynamic>.from(json['workingHours'] as Map)
          : null,
    );
  }
}

class MenuDetailResponse {
  const MenuDetailResponse({
    required this.menu,
    required this.itemsCount,
    required this.activeItemsCount,
    required this.categoriesCount,
    required this.views,
    required this.qrScans,
  });

  final MenuModel menu;
  final int itemsCount;
  final int activeItemsCount;
  final int categoriesCount;
  final int views;
  final int qrScans;

  factory MenuDetailResponse.fromJson(Map<String, dynamic> json) {
    return MenuDetailResponse(
      menu: MenuModel.fromJson(json['menu'] as Map<String, dynamic>),
      itemsCount: (json['itemsCount'] as num?)?.toInt() ?? 0,
      activeItemsCount: (json['activeItemsCount'] as num?)?.toInt() ?? 0,
      categoriesCount: (json['categoriesCount'] as num?)?.toInt() ?? 0,
      views: (json['views'] as num?)?.toInt() ?? 0,
      qrScans: (json['qrScans'] as num?)?.toInt() ?? 0,
    );
  }
}

class SlugCheckResponse {
  const SlugCheckResponse({
    required this.available,
    required this.slug,
    this.suggestions = const [],
  });

  final bool available;
  final String slug;
  final List<String> suggestions;

  factory SlugCheckResponse.fromJson(Map<String, dynamic> json) {
    final available = json['available'] as bool? ??
        json['isAvailable'] as bool? ??
        false;
    return SlugCheckResponse(
      available: available,
      slug: json['slug']?.toString() ?? '',
      suggestions: (json['suggestions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class PaginationMeta {
  const PaginationMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 10,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}
