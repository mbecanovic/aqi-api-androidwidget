import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/storage/local_storage_service.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.refreshIntervalMinutes = AppConstants.defaultBackgroundIntervalMinutes,
    this.hasToken = false,
    this.onboardingDismissed = false,
  });

  final ThemeMode themeMode;
  final int refreshIntervalMinutes;
  final bool hasToken;
  final bool onboardingDismissed;

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? refreshIntervalMinutes,
    bool? hasToken,
    bool? onboardingDismissed,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      refreshIntervalMinutes:
          refreshIntervalMinutes ?? this.refreshIntervalMinutes,
      hasToken: hasToken ?? this.hasToken,
      onboardingDismissed: onboardingDismissed ?? this.onboardingDismissed,
    );
  }
}

class SettingsRepository {
  SettingsRepository({required KeyValueStorage storage}) {
    _storage = storage;
  }

  late final KeyValueStorage _storage;

  Future<ThemeMode> loadThemeMode() async {
    final raw = await _storage.getString(StorageKeys.themeMode);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _storage.setString(StorageKeys.themeMode, value);
  }

  Future<int> loadRefreshIntervalMinutes() async {
    final stored = await _storage.getInt(StorageKeys.refreshIntervalMinutes);
    if (stored != null &&
        AppConstants.supportedBackgroundIntervalsMinutes.contains(stored)) {
      return stored;
    }
    return AppConstants.defaultBackgroundIntervalMinutes;
  }

  Future<void> saveRefreshIntervalMinutes(int minutes) async {
    final valid =
        AppConstants.supportedBackgroundIntervalsMinutes.contains(minutes)
        ? minutes
        : AppConstants.defaultBackgroundIntervalMinutes;
    await _storage.setInt(StorageKeys.refreshIntervalMinutes, valid);
  }

  Future<bool> loadOnboardingDismissed() async {
    return (await _storage.getBool(StorageKeys.onboardingDismissed)) ?? false;
  }

  Future<void> saveOnboardingDismissed(bool dismissed) async {
    await _storage.setBool(StorageKeys.onboardingDismissed, dismissed);
  }

  Future<void> resetAllSettings() async {
    await _storage.clearKeys(const [
      StorageKeys.themeMode,
      StorageKeys.refreshIntervalMinutes,
      StorageKeys.widgetConfigDraft,
      StorageKeys.onboardingDismissed,
      StorageKeys.savedStations,
      StorageKeys.activeStationId,
      StorageKeys.defaultStationId,
    ]);
  }
}
