import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/owner_api_client.dart';
import '../../auth/providers/auth_providers.dart';

/// One menu the signed-in account may work on, as returned by
/// `dashboard/menus`. Deliberately smaller than `MenuModel`: this is the shared
/// picker/scope shape, not the editable menu record.
class AccountMenu {
  const AccountMenu({
    required this.id,
    this.slug,
    this.nameAr,
    this.nameEn,
    this.logo,
    this.currency,
    this.isActive = true,
    this.tableOrderingQr = false,
    this.liveOrderNotifications = false,
  });

  final int id;
  final String? slug;
  final String? nameAr;
  final String? nameEn;
  final String? logo;
  final String? currency;
  final bool isActive;

  /// Owner-plan capabilities, resolved per menu by the backend.
  final bool tableOrderingQr;
  final bool liveOrderNotifications;

  String nameFor(String locale) {
    final preferred = locale == 'ar' ? nameAr : nameEn;
    final fallback = locale == 'ar' ? nameEn : nameAr;
    for (final candidate in [preferred, fallback, slug]) {
      final value = candidate?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return '#$id';
  }

  static AccountMenu? fromJson(Map<String, dynamic> json) {
    final id = int.tryParse(json['id']?.toString() ?? '') ?? 0;
    if (id <= 0) return null;
    final capabilities = json['capabilities'];
    final caps = capabilities is Map
        ? Map<String, dynamic>.from(capabilities)
        : const <String, dynamic>{};
    return AccountMenu(
      id: id,
      slug: json['slug']?.toString(),
      nameAr: json['nameAr']?.toString(),
      nameEn: json['nameEn']?.toString(),
      logo: json['logo']?.toString(),
      currency: json['currency']?.toString(),
      isActive: json['isActive'] != false,
      tableOrderingQr: caps['tableOrderingQr'] == true,
      liveOrderNotifications: caps['liveOrderNotifications'] == true,
    );
  }
}

class AccountMenusRepository {
  AccountMenusRepository(this._client);

  final OwnerApiClient _client;

  Future<List<AccountMenu>> fetchMenus() async {
    try {
      final response = await _client.get<dynamic>('/owner/dashboard/menus');
      final data = response.data;
      final raw = data is Map ? (data['menus'] as List?) ?? const [] : const [];
      return raw
          .whereType<Map>()
          .map((e) => AccountMenu.fromJson(Map<String, dynamic>.from(e)))
          .whereType<AccountMenu>()
          .toList();
    } on DioException catch (e) {
      _client.throwApi(e, fallback: 'Failed to load menus');
    }
  }
}

final accountMenusRepositoryProvider = Provider<AccountMenusRepository>((ref) {
  return AccountMenusRepository(ref.watch(apiClientProvider));
});

/// Menus of the signed-in account, kept alive so realtime and the account
/// orders filter share one fetch. Re-runs when the session changes.
final accountMenusProvider = FutureProvider<List<AccountMenu>>((ref) async {
  final status = ref.watch(
    authControllerProvider.select((auth) => auth.status),
  );
  if (status != AuthStatus.authenticated) return const [];
  return ref.watch(accountMenusRepositoryProvider).fetchMenus();
});
