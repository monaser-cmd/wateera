import 'package:shared_preferences/shared_preferences.dart';

/// تخزين بسيط على الجهاز. مفيش سيرفر، ومفيش حساب.
abstract class AppStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class MemoryStore implements AppStore {
  MemoryStore([Map<String, String>? seed]) : _values = <String, String>{...?seed};

  final Map<String, String> _values;

  Map<String, String> get values => Map<String, String>.unmodifiable(_values);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}

class PrefsStore implements AppStore {
  PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _prefs.setString(key, value);
  }
}

class StoreKeys {
  const StoreKeys._();

  static const String settings = 'wateera.settings.v1';
  static const String sessions = 'wateera.sessions.v1';
  static const String tasks = 'wateera.tasks.v1';
  static const String prayers = 'wateera.prayers.v1';
  static const String runningSession = 'wateera.running.v1';
}
