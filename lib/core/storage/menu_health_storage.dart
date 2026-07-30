import 'package:shared_preferences/shared_preferences.dart';

const _qrDownloadedPrefix = 'menu_qr_downloaded_';
const _snoozePrefix = 'menu_health_snooze_';

class MenuHealthStorage {
  MenuHealthStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<MenuHealthStorage> create() async {
    return MenuHealthStorage(await SharedPreferences.getInstance());
  }

  String _qrKey(int menuId) => '$_qrDownloadedPrefix$menuId';

  String _snoozeKey(int menuId, String actionId) =>
      '$_snoozePrefix${menuId}_$actionId';

  bool isQrDownloaded(int menuId) => _prefs.getBool(_qrKey(menuId)) ?? false;

  Future<void> markQrDownloaded(int menuId) async {
    await _prefs.setBool(_qrKey(menuId), true);
  }

  bool isSnoozed(int menuId, String actionId) {
    final until = _prefs.getInt(_snoozeKey(menuId, actionId));
    if (until == null) return false;
    if (DateTime.now().millisecondsSinceEpoch >= until) {
      _prefs.remove(_snoozeKey(menuId, actionId));
      return false;
    }
    return true;
  }

  /// Snooze for [days] (default 7).
  Future<void> snooze(int menuId, String actionId, {int days = 7}) async {
    final until = DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;
    await _prefs.setInt(_snoozeKey(menuId, actionId), until);
  }

  Future<void> clearSnooze(int menuId, String actionId) async {
    await _prefs.remove(_snoozeKey(menuId, actionId));
  }

  /// Clears QR download flags and health snoozes for every menu.
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where(
          (k) =>
              k.startsWith(_qrDownloadedPrefix) || k.startsWith(_snoozePrefix),
        );
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }
}
