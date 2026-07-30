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
    this.currency = 'EGP',
    this.isActive = true,
    this.chatbotEnabled = true,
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
    this.wifiEnabled = false,
    this.wifiName,
    this.wifiPassword,
    this.taxEnabled = false,
    this.taxPercent,
    this.serviceEnabled = false,
    this.servicePercent,
    this.menuGroupId,
    this.menuGroupName,
    this.menuGroupMemberCount,
    this.isGroupInbox = false,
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
  final bool chatbotEnabled;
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
  final bool wifiEnabled;
  final String? wifiName;
  final String? wifiPassword;
  final bool taxEnabled;
  final double? taxPercent;
  final bool serviceEnabled;
  final double? servicePercent;
  final int? menuGroupId;
  final String? menuGroupName;
  final int? menuGroupMemberCount;
  final bool isGroupInbox;

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  MenuModel copyWith({
    bool? isActive,
    bool? chatbotEnabled,
    String? logo,
    int? menuGroupId,
    String? menuGroupName,
    int? menuGroupMemberCount,
    bool? isGroupInbox,
  }) {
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
      chatbotEnabled: chatbotEnabled ?? this.chatbotEnabled,
      theme: theme,
      createdAt: createdAt,
      updatedAt: updatedAt,
      socialFacebook: socialFacebook,
      socialInstagram: socialInstagram,
      socialTwitter: socialTwitter,
      socialWhatsapp: socialWhatsapp,
      addressAr: addressAr,
      addressEn: addressEn,
      phone: phone,
      workingHours: workingHours,
      wifiEnabled: wifiEnabled,
      wifiName: wifiName,
      wifiPassword: wifiPassword,
      taxEnabled: taxEnabled,
      taxPercent: taxPercent,
      serviceEnabled: serviceEnabled,
      servicePercent: servicePercent,
      menuGroupId: menuGroupId ?? this.menuGroupId,
      menuGroupName: menuGroupName ?? this.menuGroupName,
      menuGroupMemberCount: menuGroupMemberCount ?? this.menuGroupMemberCount,
      isGroupInbox: isGroupInbox ?? this.isGroupInbox,
    );
  }

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    final rawGroupId = json['menuGroupId'];
    final groupId = rawGroupId is num
        ? rawGroupId.toInt()
        : int.tryParse(rawGroupId?.toString() ?? '');
    final rawMemberCount = json['menuGroupMemberCount'];
    final memberCount = rawMemberCount is num
        ? rawMemberCount.toInt()
        : int.tryParse(rawMemberCount?.toString() ?? '');

    return MenuModel(
      id: (json['id'] as num).toInt(),
      uuid: json['uuid']?.toString(),
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? '',
      descriptionAr: json['descriptionAr']?.toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      logo: json['logo']?.toString(),
      currency: json['currency']?.toString() ?? 'EGP',
      isActive: json['isActive'] != false,
      chatbotEnabled: _parseChatbotEnabled(json['chatbotEnabled']),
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
      wifiEnabled: json['wifiEnabled'] == true,
      wifiName: json['wifiName']?.toString(),
      wifiPassword: json['wifiPassword']?.toString(),
      taxEnabled: json['taxEnabled'] == true,
      taxPercent: _parseNullableDouble(json['taxPercent']),
      serviceEnabled: json['serviceEnabled'] == true,
      servicePercent: _parseNullableDouble(json['servicePercent']),
      menuGroupId: groupId != null && groupId > 0 ? groupId : null,
      menuGroupName: json['menuGroupName']?.toString(),
      menuGroupMemberCount: memberCount,
      isGroupInbox: json['isGroupInbox'] == true,
    );
  }

  static double? _parseNullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static bool _parseChatbotEnabled(Object? value) {
    if (value == false || value == 0 || value == '0') return false;
    return true;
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
