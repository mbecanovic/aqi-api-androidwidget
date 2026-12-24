import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/waqi_api_client.dart';
import '../../core/storage/local_storage_service.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../features/air_quality/data/air_quality_repository.dart';
import '../../features/home_widget/services/background_refresh_service.dart';
import '../../features/home_widget/services/home_widget_sync_service.dart';
import '../../features/settings/data/settings_models.dart';
import '../../features/stations/data/stations_repository.dart';

final keyValueStorageProvider = Provider<KeyValueStorage>(
  (ref) => SharedPrefsAsyncStorage(),
);

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

final waqiApiClientProvider = Provider<WaqiApiClient>((ref) => WaqiApiClient());

final airQualityRepositoryProvider = Provider<AirQualityRepository>(
  (ref) => AirQualityRepository(
    apiClient: ref.watch(waqiApiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    storage: ref.watch(keyValueStorageProvider),
  ),
);

final stationsRepositoryProvider = Provider<StationsRepository>(
  (ref) => StationsRepository(
    apiClient: ref.watch(waqiApiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    storage: ref.watch(keyValueStorageProvider),
  ),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(storage: ref.watch(keyValueStorageProvider)),
);

final homeWidgetSyncServiceProvider = Provider<HomeWidgetSyncService>(
  (ref) => const HomeWidgetSyncService(),
);

final backgroundRefreshServiceProvider = Provider<BackgroundRefreshService>(
  (ref) => const BackgroundRefreshService(),
);
