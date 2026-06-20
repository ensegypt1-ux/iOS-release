class SubscriptionInfo {
  const SubscriptionInfo({
    required this.planId,
    required this.planName,
    required this.billingCycle,
    required this.maxMenus,
    required this.maxProductsPerMenu,
  });

  final int? planId;
  final String planName;
  final String billingCycle;
  final int maxMenus;
  final int maxProductsPerMenu;

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) {
    return SubscriptionInfo(
      planId: json['planId'] as int?,
      planName: (json['planName'] ?? 'Free').toString(),
      billingCycle: (json['billingCycle'] ?? 'free').toString(),
      maxMenus: (json['maxMenus'] as num?)?.toInt() ?? 1,
      maxProductsPerMenu: (json['maxProductsPerMenu'] as num?)?.toInt() ?? 50,
    );
  }

  bool get isFreePlan {
    final name = planName.toLowerCase().trim();
    if (name == 'pro') return false;
    if (planId == 1) return true;
    if (name == 'free') return true;
    return false;
  }
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.restaurantName,
    this.phoneNumber,
    this.profileImage,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    this.isSuspended = false,
    this.note,
    this.planType = 'free',
    this.subscription,
  });

  final int id;
  final String email;
  final String name;
  final String role;
  final String? restaurantName;
  final String? phoneNumber;
  final String? profileImage;
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final bool isSuspended;
  final String? note;
  final String planType;
  final SubscriptionInfo? subscription;

  bool get profileComplete =>
      (phoneNumber?.trim().isNotEmpty ?? false) &&
      (restaurantName?.trim().isNotEmpty ?? false);

  AuthUser copyWith({
    String? restaurantName,
    String? phoneNumber,
    bool? isPhoneVerified,
    bool? isSuspended,
    String? note,
  }) {
    return AuthUser(
      id: id,
      email: email,
      name: name,
      role: role,
      restaurantName: restaurantName ?? this.restaurantName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImage: profileImage,
      isEmailVerified: isEmailVerified,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      isSuspended: isSuspended ?? this.isSuspended,
      note: note ?? this.note,
      planType: planType,
      subscription: subscription,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'user',
      restaurantName: json['restaurantName']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      profileImage: json['profileImage']?.toString(),
      isEmailVerified: json['isEmailVerified'] == true,
      isPhoneVerified: json['isPhoneVerified'] == true,
      isSuspended: json['isSuspended'] == true,
      note: json['note']?.toString(),
      planType: json['planType']?.toString() ?? 'free',
      subscription: json['subscription'] is Map<String, dynamic>
          ? SubscriptionInfo.fromJson(json['subscription'] as Map<String, dynamic>)
          : null,
    );
  }
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;
}
