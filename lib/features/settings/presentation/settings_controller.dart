import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/services/app_providers.dart';
import '../data/settings_models.dart';

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final tokenStorage = ref.read(tokenStorageProvider);

    final results = await Future.wait([
      settingsRepo.loadThemeMode(),
      settingsRepo.loadRefreshIntervalMinutes(),
      tokenStorage.readToken(),
      settingsRepo.loadOnboardingDismissed(),
    ]);

    final themeMode = results[0] as ThemeMode;
    final interval = results[1] as int;
    final token = results[2] as String?;
    final onboardingDismissed = results[3] as bool;

    return AppSettings(
      themeMode: themeMode,
      refreshIntervalMinutes: interval,
      hasToken: token != null && token.isNotEmpty,
      onboardingDismissed: onboardingDismissed,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(themeMode: mode));
    await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
  }

  Future<void> setRefreshInterval(int minutes) async {
    final valid =
        AppConstants.supportedBackgroundIntervalsMinutes.contains(minutes)
        ? minutes
        : AppConstants.defaultBackgroundIntervalMinutes;
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(refreshIntervalMinutes: valid));
    await ref
        .read(settingsRepositoryProvider)
        .saveRefreshIntervalMinutes(valid);
    await ref
        .read(backgroundRefreshServiceProvider)
        .schedulePeriodicRefresh(valid);
  }

  Future<String?> readToken() => ref.read(tokenStorageProvider).readToken();

  Future<void> saveToken(String token, {bool validate = false}) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      throw AppException.missingToken();
    }
    if (validate) {
      await ref.read(waqiApiClientProvider).validateToken(trimmed);
    }
    await ref.read(tokenStorageProvider).writeToken(trimmed);
    await ref.read(settingsRepositoryProvider).saveOnboardingDismissed(true);

    final current = state.value ?? const AppSettings();
    state = AsyncData(
      current.copyWith(hasToken: true, onboardingDismissed: true),
    );
    await ref
        .read(backgroundRefreshServiceProvider)
        .schedulePeriodicRefresh(current.refreshIntervalMinutes);
  }

  Future<void> validateSavedOrInputToken(String? candidate) async {
    final token = candidate?.trim().isNotEmpty == true
        ? candidate!.trim()
        : (await ref.read(tokenStorageProvider).readToken() ?? '');
    if (token.isEmpty) {
      throw AppException.missingToken();
    }
    await ref.read(waqiApiClientProvider).validateToken(token);
  }

  Future<void> skipOnboarding() async {
    await ref.read(settingsRepositoryProvider).saveOnboardingDismissed(true);
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(onboardingDismissed: true));
  }

  Future<void> clearToken() async {
    await ref.read(tokenStorageProvider).deleteToken();
    final current = state.value ?? const AppSettings();
    state = AsyncData(current.copyWith(hasToken: false));
  }

  Future<void> resetAllSettings() async {
    await ref.read(settingsRepositoryProvider).resetAllSettings();
    await ref.read(tokenStorageProvider).deleteToken();
    await ref.read(backgroundRefreshServiceProvider).cancelAll();
    state = const AsyncData(AppSettings());
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
      SettingsController.new,
    );
