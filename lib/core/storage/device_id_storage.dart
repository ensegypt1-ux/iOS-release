import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

const _deviceIdKey = 'ens_owner_device_id';

class DeviceIdStorage {
  DeviceIdStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<DeviceIdStorage> create() async {
    return DeviceIdStorage(await SharedPreferences.getInstance());
  }

  Future<String> getOrCreateDeviceId() async {
    final existing = _prefs.getString(_deviceIdKey)?.trim();
    if (existing != null && existing.isNotEmpty) return existing;

    const uuid = Uuid();
    final generated = uuid.v4();
    await _prefs.setString(_deviceIdKey, generated);
    return generated;
  }
}
