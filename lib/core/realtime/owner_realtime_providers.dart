import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/firebase_messaging_providers.dart';
import '../firebase/notification_navigation.dart';
import '../network/owner_api_client.dart';
import '../../features/auth/providers/auth_providers.dart';
import '../../features/menus/data/account_menus_repository.dart';
import '../../features/notifications/providers/notifications_providers.dart';
import 'owner_socket_service.dart';

/// Per-menu refresh signal for order surfaces.
///
/// Screens compare [epoch] against the last epoch they loaded, so a signal
/// raised while a screen is closed is still honoured on its next build.
@immutable
class OwnerOrderSignal {
  const OwnerOrderSignal({
    this.epoch = 0,
    this.newOrderEpoch = 0,
    this.changedOrderId,
  });

  /// Bumped for every event that can change order lists.
  final int epoch;

  /// Bumped only for newly created pending calls/orders.
  final int newOrderEpoch;

  /// Last order id reported as changed (detail sheets refresh on match).
  final int? changedOrderId;
}

final ownerOrderSignalsProvider =
    NotifierProvider<OwnerOrderSignalRegistry, Map<int, OwnerOrderSignal>>(
      OwnerOrderSignalRegistry.new,
    );

class OwnerOrderSignalRegistry extends Notifier<Map<int, OwnerOrderSignal>> {
  @override
  Map<int, OwnerOrderSignal> build() => const {};

  void bump(int menuId, {bool newOrder = false, int? changedOrderId}) {
    final current = state[menuId] ?? const OwnerOrderSignal();
    state = {
      ...state,
      menuId: OwnerOrderSignal(
        epoch: current.epoch + 1,
        newOrderEpoch: current.newOrderEpoch + (newOrder ? 1 : 0),
        changedOrderId: changedOrderId ?? current.changedOrderId,
      ),
    };
  }

  void reset() => state = const {};

  OwnerOrderSignal signalFor(int menuId) =>
      state[menuId] ?? const OwnerOrderSignal();
}

/// Reads the live signal for [menuId] without rebuilding on other menus.
final ownerOrderSignalProvider = Provider.family<OwnerOrderSignal, int>((
  ref,
  menuId,
) {
  final signals = ref.watch(ownerOrderSignalsProvider);
  return signals[menuId] ?? const OwnerOrderSignal();
});

/// "Something changed on some menu" — for account-wide surfaces that cannot
/// name the menus they are showing.
@immutable
class OwnerAccountOrderSignal {
  const OwnerAccountOrderSignal({this.epoch = 0, this.newOrderEpoch = 0});

  final int epoch;
  final int newOrderEpoch;

  @override
  bool operator ==(Object other) =>
      other is OwnerAccountOrderSignal &&
      other.epoch == epoch &&
      other.newOrderEpoch == newOrderEpoch;

  @override
  int get hashCode => Object.hash(epoch, newOrderEpoch);
}

final ownerAnyMenuOrderSignalProvider = Provider<OwnerAccountOrderSignal>((ref) {
  final signals = ref.watch(ownerOrderSignalsProvider);
  var epoch = 0;
  var newOrderEpoch = 0;
  for (final signal in signals.values) {
    epoch += signal.epoch;
    newOrderEpoch += signal.newOrderEpoch;
  }
  return OwnerAccountOrderSignal(epoch: epoch, newOrderEpoch: newOrderEpoch);
});

final ownerSocketServiceProvider = Provider<OwnerSocketService>((ref) {
  final service = OwnerSocketService();
  ref.onDispose(service.dispose);
  return service;
});

/// Single entry point for realtime order refreshes.
///
/// Socket.IO covers the foreground, FCM covers background and terminated
/// states, and both funnel through here so a menu is never refreshed twice for
/// the same event.
class OwnerRealtimeController {
  OwnerRealtimeController(this._ref, this._socket) {
    _socket.onSubscribeFailure = _onSubscribeFailure;
    _eventSubscription = _socket.events.listen(_onSocketEvent);
  }

  static const _coalesceWindow = Duration(milliseconds: 350);

  final Ref _ref;
  final OwnerSocketService _socket;
  late final StreamSubscription<OwnerSocketEvent> _eventSubscription;

  final _timers = <int, Timer>{};
  final _pendingNewOrder = <int>{};
  final _pendingChangedOrderId = <int, int>{};
  final _lastEventKeys = <int, String>{};

  bool _recoveringAuth = false;

  void start(String accessToken) => _socket.start(token: accessToken);

  void watchMenu(int menuId) => _socket.watchMenu(menuId);

  void unwatchMenu(int menuId) {
    _socket.unwatchMenu(menuId);
    _timers.remove(menuId)?.cancel();
    _pendingNewOrder.remove(menuId);
    _pendingChangedOrderId.remove(menuId);
    _lastEventKeys.remove(menuId);
  }

  void pause() => _socket.pause();

  void resume() {
    _socket.resume();
    unawaited(retryPushRegistrationOnResume(_ref));
    _refreshNotificationInbox();
  }

  void stop() {
    _socket.stop();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _pendingNewOrder.clear();
    _pendingChangedOrderId.clear();
    _lastEventKeys.clear();
    _recoveringAuth = false;
    try {
      _ref.read(ownerOrderSignalsProvider.notifier).reset();
    } catch (_) {
      // Container disposed during logout.
    }
  }

  void _onSocketEvent(OwnerSocketEvent event) {
    final key = '${event.menuId}:${event.dedupeKey}';
    if (event.kind != OwnerSocketEventKind.activityUpdated &&
        event.kind != OwnerSocketEventKind.subscribed &&
        _lastEventKeys[event.menuId] == key) {
      return;
    }
    _lastEventKeys[event.menuId] = key;

    if (event.kind == OwnerSocketEventKind.subscribed) {
      _recoveringAuth = false;
    }

    final isNewOrder =
        event.kind == OwnerSocketEventKind.tableCall && event.isPending;
    final changedId = event.kind == OwnerSocketEventKind.tableCallChanged
        ? event.callId
        : null;

    _scheduleRefresh(
      event.menuId,
      newOrder: isNewOrder,
      changedOrderId: changedId,
    );
  }

  /// Refreshes order data after a push notification.
  ///
  /// Skipped when the socket already covers the menu, which is what prevents
  /// duplicate refreshes from socket plus FCM.
  void handlePushData(Map<String, dynamic> data, {required bool fromTap}) {
    if (!isOrderActivityPush(data)) {
      // Everything else that reaches the device also lands in the inbox.
      _refreshNotificationInbox();
      return;
    }
    final menuId = pushMenuId(data);
    if (menuId == null) return;

    if (!fromTap && _socket.isConnected && _socket.isSubscribed(menuId)) {
      return;
    }

    if (fromTap) {
      _timers.remove(menuId)?.cancel();
      _bumpNow(menuId, newOrder: true);
      return;
    }

    _scheduleRefresh(menuId, newOrder: true);
  }

  void _scheduleRefresh(
    int menuId, {
    bool newOrder = false,
    int? changedOrderId,
  }) {
    if (newOrder) _pendingNewOrder.add(menuId);
    if (changedOrderId != null) {
      _pendingChangedOrderId[menuId] = changedOrderId;
    }

    if (_timers.containsKey(menuId)) return;
    _timers[menuId] = Timer(_coalesceWindow, () {
      _timers.remove(menuId);
      _bumpNow(
        menuId,
        newOrder: _pendingNewOrder.remove(menuId),
        changedOrderId: _pendingChangedOrderId.remove(menuId),
      );
    });
  }

  void _refreshNotificationInbox() {
    try {
      _ref.invalidate(ownerNotificationsProvider);
    } catch (_) {
      // Container disposed — nothing to refresh.
    }
  }

  void _bumpNow(int menuId, {bool newOrder = false, int? changedOrderId}) {
    try {
      _ref
          .read(ownerOrderSignalsProvider.notifier)
          .bump(
            menuId,
            newOrder: newOrder,
            changedOrderId: changedOrderId,
          );
    } catch (_) {
      // Container disposed — nothing to refresh.
    }
  }

  /// One authenticated probe drives the api client's shared refresh; the auth
  /// state listener then resubscribes with the rotated token.
  void _onSubscribeFailure(OwnerSubscribeFailure failure) {
    if (failure != OwnerSubscribeFailure.auth) return;
    if (_recoveringAuth) return;
    _recoveringAuth = true;

    unawaited(
      _ref
          .read(apiClientProvider)
          .get<Map<String, dynamic>>('/owner/auth/me')
          .then((_) {}, onError: (_) {}),
    );
  }

  void dispose() {
    _socket.onSubscribeFailure = null;
    unawaited(_eventSubscription.cancel());
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
  }
}

final ownerRealtimeControllerProvider = Provider<OwnerRealtimeController>((ref) {
  final controller = OwnerRealtimeController(
    ref,
    ref.watch(ownerSocketServiceProvider),
  );
  ref.onDispose(controller.dispose);

  ref.listen<AsyncValue<dynamic>>(firebaseMessagingServiceProvider, (
    previous,
    next,
  ) {
    next.whenData((service) {
      service.onPushData = controller.handlePushData;
    });
  }, fireImmediately: true);

  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    final token = next.status == AuthStatus.authenticated
        ? next.session?.accessToken
        : null;
    if (token == null || token.isEmpty) {
      if (previous?.session != null) controller.stop();
      return;
    }
    controller.start(token);
  }, fireImmediately: true);

  return controller;
});

/// Subscribes the current menu room for as long as a screen watches it.
///
/// Idempotent against [ownerRealtimeAllMenusProvider]: the socket counts
/// watchers, so this only adds a hold on a room the account watcher already
/// keeps open.
final ownerRealtimeMenuProvider = Provider.autoDispose.family<int, int>((
  ref,
  menuId,
) {
  final controller = ref.watch(ownerRealtimeControllerProvider);
  controller.watchMenu(menuId);
  ref.onDispose(() => controller.unwatchMenu(menuId));
  return menuId;
});

/// Ceiling on always-on subscriptions. Large accounts subscribe to their newest
/// menus only rather than emitting an unbounded burst of joins on launch.
const kOwnerRealtimeMenuCap = 25;

/// Applies a desired subscription set as a diff.
///
/// A plain watch-all/unwatch-all on every rebuild would drop the socket for a
/// moment each time the menu list refreshes, so only the difference is applied.
class _OwnerAccountMenuWatcher {
  _OwnerAccountMenuWatcher(this._controller);

  final OwnerRealtimeController _controller;
  var _watched = <int>{};

  List<int> get watched => _watched.toList(growable: false);

  void apply(Iterable<int> menuIds) {
    final next = menuIds.toSet();
    for (final menuId in next.difference(_watched)) {
      _controller.watchMenu(menuId);
    }
    for (final menuId in _watched.difference(next)) {
      _controller.unwatchMenu(menuId);
    }
    _watched = next;
  }
}

final _ownerAccountMenuWatcherProvider = Provider<_OwnerAccountMenuWatcher>((
  ref,
) {
  final watcher = _OwnerAccountMenuWatcher(
    ref.watch(ownerRealtimeControllerProvider),
  );
  ref.onDispose(() => watcher.apply(const []));
  return watcher;
});

/// Keeps every menu of the account subscribed while signed in, so an order on a
/// menu whose screen is closed still arrives as a live refresh instead of
/// waiting for the next manual reload.
///
/// Returns the menu ids actually subscribed.
final ownerRealtimeAllMenusProvider = Provider<List<int>>((ref) {
  final watcher = ref.watch(_ownerAccountMenuWatcherProvider);
  final authenticated = ref.watch(
    authControllerProvider.select(
      (auth) => auth.status == AuthStatus.authenticated,
    ),
  );

  // A reload of the menu list must not unsubscribe everything while it is in
  // flight, so a pending fetch leaves the current set alone.
  final menus = authenticated
      ? ref.watch(accountMenusProvider).asData?.value
      : const <AccountMenu>[];
  if (menus == null) return watcher.watched;

  final ids =
      menus.map((menu) => menu.id).where((id) => id > 0).toList()
        ..sort((a, b) => b.compareTo(a));
  final subscribed = ids.take(kOwnerRealtimeMenuCap).toList(growable: false);

  watcher.apply(subscribed);
  return subscribed;
});

/// Disconnects realtime in the background and restores it on resume.
class OwnerRealtimeLifecycleObserver extends ConsumerStatefulWidget {
  const OwnerRealtimeLifecycleObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OwnerRealtimeLifecycleObserver> createState() =>
      _OwnerRealtimeLifecycleObserverState();
}

class _OwnerRealtimeLifecycleObserverState
    extends ConsumerState<OwnerRealtimeLifecycleObserver>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(ownerRealtimeControllerProvider);
    if (state == AppLifecycleState.resumed) {
      controller.resume();
    } else if (state == AppLifecycleState.paused) {
      controller.pause();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
