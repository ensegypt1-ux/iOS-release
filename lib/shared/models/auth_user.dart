import '../../core/subscription/plan_capabilities.dart';
import '../../core/utils/json_parsers.dart';
import '../../core/auth/owner_auth_method.dart';

class SubscriptionInfo {
  const SubscriptionInfo({
    required this.planId,
    required this.planName,
    required this.billingCycle,
    required this.maxMenus,
    required this.maxProductsPerMenu,
    this.extraMenus = 0,
    this.effectiveMaxMenus,
    this.extraMenuPrice,
    this.capabilities,
    this.isInGracePeriod = false,
    this.canRenewPro = false,
  });

  final int? planId;
  final String planName;
  final String billingCycle;
  final int maxMenus;
  final int maxProductsPerMenu;
  final int extraMenus;
  final int? effectiveMaxMenus;
  final double? extraMenuPrice;
  final PlanCapabilities? capabilities;
  final bool isInGracePeriod;
  final bool canRenewPro;

  /// Same formula as web `getEffectiveMaxMenus`.
  int get resolvedMaxMenus => effectiveMaxMenus ?? (maxMenus + extraMenus);

  PlanCapabilities get resolvedCapabilities {
    if (capabilities != null) return capabilities!;
    if (isFreePlan) return PlanCapabilities.freeDefaults;
    return PlanCapabilities.proDefaults;
  }

  factory SubscriptionInfo.fromJson(Map<String, dynamic> json) {
    final planName = (json['planName'] ?? json['plan'] ?? 'Free').toString();
    final planIdRaw = json['planId'];
    final planId = planIdRaw == null ? null : parseIntSafe(planIdRaw);
    final isFree = _isFreePlan(planId: planId, planName: planName);
    final effectiveRaw = json['effectiveMaxMenus'];
    return SubscriptionInfo(
      planId: planId,
      planName: planName,
      billingCycle: (json['billingCycle'] ?? 'free').toString(),
      maxMenus: parseIntSafe(json['maxMenus'], 1),
      maxProductsPerMenu: parseIntSafe(json['maxProductsPerMenu'], 50),
      extraMenus: parseIntSafe(json['extraMenus'], 0),
      effectiveMaxMenus:
          effectiveRaw == null ? null : parseIntSafe(effectiveRaw),
      extraMenuPrice: parseDoubleSafe(json['extraMenuPrice']),
      capabilities: PlanCapabilities.normalize(
        json['capabilities'],
        fallback: isFree
            ? PlanCapabilities.freeDefaults
            : PlanCapabilities.proDefaults,
      ),
      isInGracePeriod: json['isInGracePeriod'] == true,
      canRenewPro: json['canRenewPro'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'planId': planId,
        'planName': planName,
        'billingCycle': billingCycle,
        'maxMenus': maxMenus,
        'maxProductsPerMenu': maxProductsPerMenu,
        'extraMenus': extraMenus,
        'effectiveMaxMenus': effectiveMaxMenus,
        'extraMenuPrice': extraMenuPrice,
        'capabilities': capabilities?.toJson(),
        'isInGracePeriod': isInGracePeriod,
        'canRenewPro': canRenewPro,
      };

  bool get isFreePlan => _isFreePlan(planId: planId, planName: planName);

  static bool _isFreePlan({int? planId, required String planName}) {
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

  PlanCapabilities get planCapabilities =>
      subscription?.resolvedCapabilities ?? PlanCapabilities.freeDefaults;

  AuthUser copyWith({
    String? restaurantName,
    String? phoneNumber,
    bool? isPhoneVerified,
    bool? isSuspended,
    String? note,
    SubscriptionInfo? subscription,
    String? profileImage,
    String? name,
  }) {
    return AuthUser(
      id: id,
      email: email,
      name: name ?? this.name,
      role: role,
      restaurantName: restaurantName ?? this.restaurantName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profileImage: profileImage ?? this.profileImage,
      isEmailVerified: isEmailVerified,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      isSuspended: isSuspended ?? this.isSuspended,
      note: note ?? this.note,
      planType: planType,
      subscription: subscription ?? this.subscription,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final id = idRaw is num
        ? idRaw.toInt()
        : int.tryParse(idRaw?.toString() ?? '') ?? 0;
    return AuthUser(
      id: id,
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
      subscription: json['subscription'] is Map
          ? SubscriptionInfo.fromJson(
              Map<String, dynamic>.from(json['subscription'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'role': role,
        'restaurantName': restaurantName,
        'phoneNumber': phoneNumber,
        'profileImage': profileImage,
        'isEmailVerified': isEmailVerified,
        'isPhoneVerified': isPhoneVerified,
        'isSuspended': isSuspended,
        'note': note,
        'planType': planType,
        'subscription': subscription?.toJson(),
      };
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    this.authMethod = OwnerAuthMethod.email,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;
  final OwnerAuthMethod authMethod;

  bool get isPasswordAccount => authMethod == OwnerAuthMethod.email;

  bool get isGoogleAccount => authMethod == OwnerAuthMethod.google;

  AuthSession copyWith({
    AuthUser? user,
    String? accessToken,
    String? refreshToken,
    OwnerAuthMethod? authMethod,
  }) {
    return AuthSession(
      user: user ?? this.user,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      authMethod: authMethod ?? this.authMethod,
    );
  }
}
