import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/core/realtime/owner_socket_service.dart';

/// The account watcher and an open menu screen both hold the same room, so a
/// single `unwatchMenu` from either must not take it away from the other.
void main() {
  test('holds a menu until every watcher has released it', () {
    final service = OwnerSocketService();
    addTearDown(service.dispose);

    service.watchMenu(12);
    service.watchMenu(12);
    expect(service.watchCount(12), 2);

    service.unwatchMenu(12);
    expect(service.watchCount(12), 1);

    service.unwatchMenu(12);
    expect(service.watchCount(12), 0);
  });

  test('counts menus independently', () {
    final service = OwnerSocketService();
    addTearDown(service.dispose);

    service.watchMenu(12);
    service.watchMenu(19);
    service.watchMenu(19);

    service.unwatchMenu(19);
    expect(service.watchCount(12), 1);
    expect(service.watchCount(19), 1);
  });

  test('ignores an unwatch for a menu nobody holds', () {
    final service = OwnerSocketService();
    addTearDown(service.dispose);

    service.unwatchMenu(12);
    expect(service.watchCount(12), 0);

    service.watchMenu(12);
    expect(service.watchCount(12), 1);
  });

  test('rejects non-positive menu ids', () {
    final service = OwnerSocketService();
    addTearDown(service.dispose);

    service.watchMenu(0);
    service.watchMenu(-3);
    expect(service.watchCount(0), 0);
    expect(service.watchCount(-3), 0);
  });

  test('logout drops every watcher', () {
    final service = OwnerSocketService();
    addTearDown(service.dispose);

    service.watchMenu(12);
    service.watchMenu(12);
    service.watchMenu(19);

    service.stop();
    expect(service.watchCount(12), 0);
    expect(service.watchCount(19), 0);
  });
}
