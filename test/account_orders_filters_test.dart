import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/core/network/owner_api_client.dart';
import 'package:ens_owner_app/features/menus/data/account_menus_repository.dart';
import 'package:ens_owner_app/features/orders/data/account_orders_repository.dart';
import 'package:ens_owner_app/features/orders/screens/account_orders_screen.dart';
import 'package:ens_owner_app/shared/models/menu_activity.dart';

/// One recorded call to the repository, so a test can assert on what the
/// filters actually asked for rather than on rendered chips alone.
class _Call {
  _Call({
    required this.active,
    required this.channel,
    this.menuId,
    this.status,
    this.query,
  });

  final bool active;
  final String channel;
  final int? menuId;
  final String? status;
  final String? query;
}

class _FakeAccountOrdersRepository implements AccountOrdersRepository {
  final calls = <_Call>[];

  static const _menus = [
    AccountMenu(id: 7, nameEn: 'Downtown', nameAr: 'وسط البلد'),
    AccountMenu(id: 9, nameEn: 'Marina', nameAr: 'مارينا'),
  ];

  @override
  Future<AccountOrdersPage> fetchOrders({
    required String channel,
    int page = 1,
    int limit = 15,
    int? menuId,
    String? query,
    String? dateFrom,
    String? dateTo,
    String? status,
  }) async {
    calls.add(
      _Call(
        active: false,
        channel: channel,
        menuId: menuId,
        status: status,
        query: query,
      ),
    );
    return const AccountOrdersPage(
      page: MenuActivityPage(entries: [], totalPages: 1, page: 1),
      menus: _menus,
    );
  }

  @override
  Future<AccountOrdersPage> fetchActiveOrders({
    required String channel,
    int? menuId,
    String? query,
    int pageSize = 50,
  }) async {
    calls.add(
      _Call(active: true, channel: channel, menuId: menuId, query: query),
    );
    return const AccountOrdersPage(
      page: MenuActivityPage(entries: [], totalPages: 1, page: 1),
      menus: _menus,
    );
  }

  @override
  Future<Never> fetchOrderDetail(int entryId) =>
      throw UnimplementedError('not used by the filter tests');
}

class _EnglishLocale extends LocaleNotifier {
  @override
  String build() => 'en';
}

Future<_FakeAccountOrdersRepository> _pumpScreen(WidgetTester tester) async {
  final repo = _FakeAccountOrdersRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountOrdersRepositoryProvider.overrideWithValue(repo),
        accountMenusProvider.overrideWith((ref) async => const <AccountMenu>[]),
        localeProvider.overrideWith(_EnglishLocale.new),
      ],
      child: const MaterialApp(home: AccountOrdersScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('opens on the active table tab', (tester) async {
    final repo = await _pumpScreen(tester);

    expect(repo.calls, hasLength(1));
    expect(repo.calls.single.active, isTrue);
    expect(repo.calls.single.channel, 'table');
    expect(repo.calls.single.menuId, isNull);
  });

  testWidgets('menu chips come from the response and scope the next fetch', (
    tester,
  ) async {
    final repo = await _pumpScreen(tester);

    expect(find.text('Downtown'), findsOneWidget);
    expect(find.text('Marina'), findsOneWidget);

    await tester.tap(find.text('Marina'));
    await tester.pumpAndSettle();

    expect(repo.calls.last.menuId, 9);
    expect(repo.calls.last.channel, 'table');

    // Re-tapping the selected menu must not spend a request.
    final before = repo.calls.length;
    await tester.tap(find.text('Marina'));
    await tester.pumpAndSettle();
    expect(repo.calls, hasLength(before));
  });

  testWidgets('switching channel clears the menu filter', (tester) async {
    final repo = await _pumpScreen(tester);

    await tester.tap(find.text('Downtown'));
    await tester.pumpAndSettle();
    expect(repo.calls.last.menuId, 7);

    await tester.tap(find.text('Online orders'));
    await tester.pumpAndSettle();

    expect(repo.calls.last.channel, 'delivery');
    expect(
      repo.calls.last.menuId,
      isNull,
      reason: 'a menu without delivery would filter the list down to nothing',
    );
  });

  testWidgets('completed tab asks for delivered orders through the page route', (
    tester,
  ) async {
    final repo = await _pumpScreen(tester);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(repo.calls.last.active, isFalse);
    expect(repo.calls.last.status, 'delivered');
  });
}
