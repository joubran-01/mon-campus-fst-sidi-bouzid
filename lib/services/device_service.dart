import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceService {
  static const _key = 'mc_device_id_v1';

  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_key);
    if (existing != null && existing.isNotEmpty) return existing;
    final rnd = Random.secure();
    final id =
        'dev-${DateTime.now().millisecondsSinceEpoch}-${List.generate(12, (_) => rnd.nextInt(16).toRadixString(16)).join()}';
    await prefs.setString(_key, id);
    return id;
  }
}
