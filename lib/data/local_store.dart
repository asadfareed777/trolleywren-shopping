import 'package:shared_preferences/shared_preferences.dart';

/// Tiny key-value store so the bag and wishlist survive restarts. Reads are synchronous
/// (SharedPreferences is loaded once at startup); writes complete in the background.
abstract interface class LocalStore {
  String? read(String key);
  Future<void> write(String key, String value);
}

class InMemoryStore implements LocalStore {
  InMemoryStore([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}

class PrefsStore implements LocalStore {
  PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);
}
