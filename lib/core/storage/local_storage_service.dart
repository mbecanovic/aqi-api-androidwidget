import 'package:shared_preferences/shared_preferences.dart';

/// Cross-isolate safe key-value storage abstraction.
abstract class KeyValueStorage {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<int?> getInt(String key);
  Future<void> setInt(String key, int value);
  Future<bool?> getBool(String key);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
  Future<void> clearKeys(Iterable<String> keys);
}

/// Uses [SharedPreferencesAsync] which reads/writes directly from Android
/// SharedPreferences without an isolate-local cache, preventing stale reads
/// between UI and background isolates.
class SharedPrefsAsyncStorage implements KeyValueStorage {
  SharedPrefsAsyncStorage({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<int?> getInt(String key) => _prefs.getInt(key);

  @override
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<bool?> getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);

  @override
  Future<void> clearKeys(Iterable<String> keys) =>
      _prefs.clear(allowList: keys.toSet());
}

class StorageKeys {
  StorageKeys._();

  static const String savedStations = 'aquarius_saved_stations_v1';
  static const String activeStationId = 'aquarius_active_station_id_v1';
  static const String defaultStationId = 'aquarius_default_station_id_v1';
  static const String themeMode = 'aquarius_theme_mode_v1';
  static const String refreshIntervalMinutes = 'aquarius_refresh_interval_v1';
  static const String widgetConfigDraft = 'aquarius_widget_draft_v1';
  static const String onboardingDismissed = 'aquarius_onboarding_done_v1';
  static const String lastFetchGuardPrefix = 'aquarius_fetch_guard_';
  static const String stationSnapshotPrefix = 'aquarius_snapshot_v1_';

  static String snapshotKey(String stationId) =>
      '$stationSnapshotPrefix${stationId.trim()}';

  static String fetchGuardKey(String stationId) =>
      '$lastFetchGuardPrefix${stationId.trim()}';
}
