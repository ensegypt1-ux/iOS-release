import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

enum MenuActivityActionKind { created, updated, deleted }

enum MenuActivityEntityType {
  category,
  item,
  table,
  ad,
  staff,
  settings,
  theme,
  contact,
  workingHours,
  menu,
  import,
  order,
}

class LocalMenuActivityEvent {
  const LocalMenuActivityEvent({
    required this.id,
    required this.menuId,
    required this.actionKind,
    required this.entityType,
    this.entityId,
    this.entityName,
    required this.createdAt,
  });

  final String id;
  final int menuId;
  final MenuActivityActionKind actionKind;
  final MenuActivityEntityType entityType;
  final String? entityId;
  final String? entityName;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'menuId': menuId,
        'actionKind': actionKind.name,
        'entityType': entityType.name,
        'entityId': entityId,
        'entityName': entityName,
        'createdAt': createdAt,
      };

  factory LocalMenuActivityEvent.fromJson(Map<String, dynamic> json) {
    return LocalMenuActivityEvent(
      id: json['id']?.toString() ?? '',
      menuId: (json['menuId'] as num?)?.toInt() ?? 0,
      actionKind: MenuActivityActionKind.values.firstWhere(
        (k) => k.name == json['actionKind'],
        orElse: () => MenuActivityActionKind.updated,
      ),
      entityType: MenuActivityEntityType.values.firstWhere(
        (t) => t.name == json['entityType'],
        orElse: () => MenuActivityEntityType.settings,
      ),
      entityId: json['entityId']?.toString(),
      entityName: json['entityName']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}

class MenuActivityLocalStore {
  MenuActivityLocalStore(this._prefs);

  static const _keyPrefix = 'menu_activity_v1_';
  static const _maxEventsPerMenu = 400;

  final SharedPreferences _prefs;

  static Future<MenuActivityLocalStore> create() async {
    return MenuActivityLocalStore(await SharedPreferences.getInstance());
  }

  String _key(int menuId) => '$_keyPrefix$menuId';

  Future<List<LocalMenuActivityEvent>> loadEvents(int menuId) async {
    final raw = _prefs.getString(_key(menuId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List? ?? [];
      return list
          .whereType<Map>()
          .map((e) => LocalMenuActivityEvent.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .where((e) => e.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> append(LocalMenuActivityEvent event) async {
    final events = await loadEvents(event.menuId);
    final next = [event, ...events];
    if (next.length > _maxEventsPerMenu) {
      next.removeRange(_maxEventsPerMenu, next.length);
    }
    await _prefs.setString(
      _key(event.menuId),
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearMenu(int menuId) async {
    await _prefs.remove(_key(menuId));
  }

  /// Removes all locally stored activity events (all menus).
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_keyPrefix));
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}

class MenuActivityRecorder {
  MenuActivityRecorder(this._store);

  final MenuActivityLocalStore _store;
  static const _uuid = Uuid();

  Future<void> record({
    required int menuId,
    required MenuActivityActionKind actionKind,
    required MenuActivityEntityType entityType,
    String? entityId,
    String? entityName,
  }) async {
    if (menuId <= 0) return;
    final name = entityName?.trim();
    await _store.append(
      LocalMenuActivityEvent(
        id: _uuid.v4(),
        menuId: menuId,
        actionKind: actionKind,
        entityType: entityType,
        entityId: entityId,
        entityName: name != null && name.isNotEmpty ? name : null,
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    onRecorded?.call();
  }

  /// Called after each successful [record] so UI can refresh the activity log.
  void Function()? onRecorded;

  Future<List<LocalMenuActivityEvent>> eventsForMenu(int menuId) {
    return _store.loadEvents(menuId);
  }
}

String? localizedNameFromBody(Map<String, dynamic> body, {String locale = 'ar'}) {
  final nameAr = body['nameAr']?.toString().trim();
  final nameEn = body['nameEn']?.toString().trim();
  final name = body['name']?.toString().trim();
  if (locale == 'ar') return nameAr ?? nameEn ?? name;
  return nameEn ?? nameAr ?? name;
}
