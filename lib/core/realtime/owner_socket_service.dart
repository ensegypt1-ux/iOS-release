import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../config/env.dart';

/// Kinds of live order activity broadcast by the Express Socket.IO server
/// (`staffIoBroadcast.ts`).
enum OwnerSocketEventKind {
  /// `menu:activity_updated` — refetch signal for a menu.
  activityUpdated,

  /// `staff:table_call` — a guest created a call/order.
  tableCall,

  /// `staff:table_call_changed` — confirm, cancel, or staff edit.
  tableCallChanged,

  /// Local signal: a menu room was (re)joined, so lists may be stale.
  subscribed,
}

class OwnerSocketEvent {
  const OwnerSocketEvent({
    required this.kind,
    required this.menuId,
    this.payload = const {},
  });

  final OwnerSocketEventKind kind;
  final int menuId;
  final Map<String, dynamic> payload;

  int? get callId {
    final raw = payload['id']?.toString().trim();
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  String get status =>
      payload['status']?.toString().trim().toLowerCase() ?? '';

  bool get isPending => status.isEmpty || status == 'pending';

  /// Stable identity used to drop exact repeats of the same broadcast.
  String get dedupeKey {
    if (kind == OwnerSocketEventKind.activityUpdated ||
        kind == OwnerSocketEventKind.subscribed) {
      return kind.name;
    }
    final at = payload['at']?.toString() ?? '';
    final edited = payload['lastEditedAt']?.toString() ?? '';
    return '${kind.name}:${callId ?? ''}:$status:$at:$edited';
  }
}

/// Reasons a `dashboard:menu_subscribe` ack can fail (server contract).
enum OwnerSubscribeFailure { auth, forbidden, invalidMenu, unknown }

/// Owner realtime client for the Express Socket.IO server.
///
/// Follows the web dashboard contract exactly: one socket, one
/// `dashboard:menu_subscribe { token, menuId }` per watched menu, and the same
/// three broadcast events. No new server events are introduced, and the
/// staff-only `staff:join` handler is never used (it rejects owners).
class OwnerSocketService {
  OwnerSocketService();

  static const _reconnectDelays = <Duration>[
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 10),
  ];

  io.Socket? _socket;
  String? _token;
  bool _connecting = false;
  bool _paused = false;
  bool _stopped = true;
  int _reconnectAttempt = 0;
  Timer? _reconnectTimer;

  /// Watchers per menu. Reference counted because several holders — an open
  /// screen and the always-on account watcher — can want the same room, and
  /// whichever one lets go first must not take the room away from the other.
  final _watchCounts = <int, int>{};
  final _subscribedMenuIds = <int>{};

  Iterable<int> get _desiredMenuIds => _watchCounts.keys;

  final _eventController = StreamController<OwnerSocketEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  Stream<OwnerSocketEvent> get events => _eventController.stream;
  Stream<bool> get connectionChanges => _connectionController.stream;

  /// Invoked when the server rejects the access token, so the caller can
  /// refresh it and resubscribe. Never called more than once per rejection.
  void Function(OwnerSubscribeFailure failure)? onSubscribeFailure;

  bool get isConnected => _socket?.connected == true;

  bool isSubscribed(int menuId) => _subscribedMenuIds.contains(menuId);

  /// How many holders currently want [menuId].
  int watchCount(int menuId) => _watchCounts[menuId] ?? 0;

  /// Starts (or restarts with a new token) the authenticated session.
  void start({required String token}) {
    final changed = _token != token;
    _token = token;
    _stopped = false;
    _paused = false;

    if (_socket == null) {
      _open();
      return;
    }
    if (changed) {
      // Re-run subscriptions with the new token; rooms are re-joined on ack.
      _subscribedMenuIds.clear();
      if (isConnected) {
        _subscribeAllDesired();
      } else {
        _open();
      }
    }
  }

  void watchMenu(int menuId) {
    if (menuId <= 0) return;
    final held = _watchCounts[menuId] ?? 0;
    _watchCounts[menuId] = held + 1;
    if (held > 0) return;
    if (_stopped || _token == null) return;
    if (isConnected) {
      _subscribe(menuId);
    } else {
      _open();
    }
  }

  void unwatchMenu(int menuId) {
    final remaining = (_watchCounts[menuId] ?? 0) - 1;
    if (remaining > 0) {
      _watchCounts[menuId] = remaining;
      return;
    }
    _watchCounts.remove(menuId);
    _subscribedMenuIds.remove(menuId);
    if (_watchCounts.isEmpty) {
      // Nothing left to watch: drop the connection until a screen needs it.
      _closeSocket();
    }
  }

  /// App went to the background — FCM covers alerts from here.
  void pause() {
    if (_stopped) return;
    _paused = true;
    _closeSocket();
  }

  /// App returned to the foreground.
  void resume() {
    if (_stopped || _token == null) return;
    _paused = false;
    if (isConnected || _desiredMenuIds.isEmpty) return;
    _reconnectAttempt = 0;
    _open();
  }

  /// Logout cleanup: no token, no rooms, no timers, no socket.
  void stop() {
    _stopped = true;
    _paused = false;
    _token = null;
    _watchCounts.clear();
    _closeSocket();
  }

  void _closeSocket() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _connecting = false;
    _subscribedMenuIds.clear();

    final socket = _socket;
    _socket = null;
    if (socket != null) {
      socket.dispose();
      _emitConnection(false);
    }
  }

  void _open() {
    if (_connecting || _stopped || _paused) return;
    if (_token == null || _desiredMenuIds.isEmpty) return;

    _connecting = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    try {
      _socket?.dispose();
      _subscribedMenuIds.clear();

      final socket = io.io(
        kSocketBaseUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setPath('/socket.io/')
            .disableAutoConnect()
            // Reconnection is driven here so every reconnect also re-joins the
            // menu rooms with the current access token.
            .disableReconnection()
            .build(),
      );
      _socket = socket;

      socket.onConnect((_) {
        _reconnectAttempt = 0;
        _emitConnection(true);
        _subscribeAllDesired();
      });

      socket.onDisconnect((_) {
        _subscribedMenuIds.clear();
        _emitConnection(false);
        _scheduleReconnect();
      });

      socket.onConnectError((_) => _scheduleReconnect());
      socket.onError((_) => _scheduleReconnect());

      socket.on('menu:activity_updated', (dynamic data) {
        _dispatch(OwnerSocketEventKind.activityUpdated, data);
      });
      socket.on('staff:table_call', (dynamic data) {
        _dispatch(OwnerSocketEventKind.tableCall, data);
      });
      socket.on('staff:table_call_changed', (dynamic data) {
        _dispatch(OwnerSocketEventKind.tableCallChanged, data);
      });

      socket.connect();
    } finally {
      _connecting = false;
    }
  }

  void _scheduleReconnect() {
    if (_stopped || _paused || _token == null) return;
    if (_desiredMenuIds.isEmpty) return;
    if (_reconnectTimer != null) return;

    final index = _reconnectAttempt < _reconnectDelays.length
        ? _reconnectAttempt
        : _reconnectDelays.length - 1;
    _reconnectAttempt++;

    _reconnectTimer = Timer(_reconnectDelays[index], () {
      _reconnectTimer = null;
      if (isConnected) return;
      _open();
    });
  }

  void _subscribeAllDesired() {
    for (final menuId in _desiredMenuIds.toList(growable: false)) {
      _subscribe(menuId);
    }
  }

  void _subscribe(int menuId) {
    final socket = _socket;
    final token = _token;
    if (socket == null || token == null || !socket.connected) return;

    socket.emitWithAck(
      'dashboard:menu_subscribe',
      {'token': 'Bearer $token', 'menuId': menuId},
      ack: (dynamic data) {
        final map = _asMap(data);
        if (map != null && map['ok'] == true) {
          if (!_desiredMenuIds.contains(menuId)) return;
          _subscribedMenuIds.add(menuId);
          // Anything that happened while unsubscribed is unknown to us.
          _emitEvent(
            OwnerSocketEvent(
              kind: OwnerSocketEventKind.subscribed,
              menuId: menuId,
            ),
          );
          return;
        }
        _handleSubscribeError(map?['error']?.toString());
      },
    );
  }

  void _handleSubscribeError(String? error) {
    final failure = switch (error) {
      'NO_TOKEN' || 'REVOKED' || 'AUTH_FAILED' => OwnerSubscribeFailure.auth,
      'FORBIDDEN' => OwnerSubscribeFailure.forbidden,
      'INVALID_MENU' => OwnerSubscribeFailure.invalidMenu,
      _ => OwnerSubscribeFailure.unknown,
    };
    onSubscribeFailure?.call(failure);
  }

  void _dispatch(OwnerSocketEventKind kind, dynamic data) {
    final map = _asMap(data);
    if (map == null) return;
    final menuId = int.tryParse(map['menuId']?.toString() ?? '');
    if (menuId == null || menuId <= 0) return;
    // The server broadcasts per room, but a socket may hold several rooms.
    if (!_desiredMenuIds.contains(menuId)) return;

    _emitEvent(
      OwnerSocketEvent(kind: kind, menuId: menuId, payload: map),
    );
  }

  void _emitEvent(OwnerSocketEvent event) {
    if (_eventController.isClosed) return;
    _eventController.add(event);
  }

  void _emitConnection(bool connected) {
    if (_connectionController.isClosed) return;
    _connectionController.add(connected);
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  void dispose() {
    stop();
    _eventController.close();
    _connectionController.close();
  }
}
