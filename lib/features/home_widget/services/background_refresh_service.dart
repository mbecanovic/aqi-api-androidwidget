import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:workmanager/workmanager.dart';

import '../../../core/api/waqi_api_client.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../air_quality/data/air_quality_repository.dart';
import '../../stations/data/station_models.dart';
import '../../stations/data/stations_repository.dart';
import 'home_widget_sync_service.dart';

const String _periodicUniqueTaskName = 'com.aquarius.airquality.periodic_sync';
const String _periodicTaskId = 'aquarius_periodic_sync_task';
const String _oneOffUniqueTaskName = 'com.aquarius.airquality.manual_sync';
const String _oneOffTaskId = 'aquarius_manual_sync_task';

/// Top-level WorkManager entry point invoked in a background Dart isolate.
@pragma('vm:entry-point')
void aquariusWorkmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final targetStationId = inputData?['stationId'] as String?;
    return BackgroundRefreshService.executeSync(
      specificStationId: targetStationId,
      force: taskName == _oneOffTaskId,
    );
  });
}

/// Top-level HomeWidget interactivity callback invoked when user taps
/// the manual refresh button on a Home Screen widget.
@pragma('vm:entry-point')
Future<void> aquariusHomeWidgetInteractivityCallback(Uri? uri) async {
  if (uri == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  if (uri.host == 'refresh') {
    final appWidgetId = uri.queryParameters['appWidgetId'];
    var stationId = uri.queryParameters['stationId'];

    if ((stationId == null || stationId.isEmpty) && appWidgetId != null) {
      stationId = await HomeWidget.getWidgetData<String>(
        'widget_${appWidgetId}_station_id',
      );
    }
    stationId ??= await HomeWidget.getWidgetData<String>('default_station_id');

    await BackgroundRefreshService.executeSync(
      specificStationId: stationId ?? AppConstants.defaultStationId,
      force: true,
    );
  }
}

/// Single unified background refresh coordinator using Android WorkManager +
/// HomeWidget background callbacks (never duplicating schedulers in Kotlin).
class BackgroundRefreshService {
  const BackgroundRefreshService();

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<void> initialize() async {
    if (!_isAndroid) return;
    await HomeWidget.registerInteractivityCallback(
      aquariusHomeWidgetInteractivityCallback,
    );
    await Workmanager().initialize(aquariusWorkmanagerDispatcher);
  }

  Future<void> schedulePeriodicRefresh(int intervalMinutes) async {
    if (!_isAndroid) return;
    final clampedMinutes =
        AppConstants.supportedBackgroundIntervalsMinutes.contains(
          intervalMinutes,
        )
        ? intervalMinutes
        : AppConstants.defaultBackgroundIntervalMinutes;

    await Workmanager().registerPeriodicTask(
      _periodicUniqueTaskName,
      _periodicTaskId,
      frequency: Duration(minutes: clampedMinutes),
      initialDelay: Duration(minutes: clampedMinutes),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 5),
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<void> triggerOneOffRefresh({String? stationId}) async {
    if (!_isAndroid) return;
    await Workmanager().registerOneOffTask(
      _oneOffUniqueTaskName,
      _oneOffTaskId,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 2),
      constraints: Constraints(networkType: NetworkType.connected),
      inputData: stationId != null ? {'stationId': stationId} : null,
    );
  }

  Future<void> cancelAll() async {
    if (!_isAndroid) return;
    await Workmanager().cancelAll();
  }

  /// Executes synchronization across active, default, and widget-bound stations.
  /// Deduplicates identical station IDs within the same run.
  static Future<bool> executeSync({
    String? specificStationId,
    bool force = false,
  }) async {
    try {
      final storage = SharedPrefsAsyncStorage();
      final tokenStorage = SecureTokenStorage();
      final apiClient = WaqiApiClient();
      final stationsRepo = StationsRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
        storage: storage,
      );
      final aqRepo = AirQualityRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
        storage: storage,
      );
      const widgetSync = HomeWidgetSyncService();

      final savedStations = await stationsRepo.loadSavedStations();
      await widgetSync.syncStationsSummary(savedStations);

      final token = await tokenStorage.readToken();
      if (token == null || token.isEmpty) {
        return true;
      }

      final targetIds = <String>{};
      if (specificStationId != null && specificStationId.trim().isNotEmpty) {
        targetIds.add(specificStationId.trim());
      } else {
        final activeId = await stationsRepo.loadActiveStationId();
        targetIds.add(activeId);

        final installedWidgets = await widgetSync.getInstalledWidgets();
        for (final w in installedWidgets) {
          targetIds.add(w.stationId);
        }
      }

      var anyTransientFailure = false;

      for (final stationId in targetIds) {
        final result = await aqRepo.fetchStation(
          stationId: stationId,
          force: force,
        );

        final matchedStation = savedStations.firstWhere(
          (s) => s.id == stationId,
          orElse: () {
            final parts = SavedStation.parseCityNameParts(
              result.snapshot?.stationName ?? 'Stanica $stationId',
            );
            return SavedStation(
              id: stationId,
              city: parts.city,
              locationName: parts.location,
              country: parts.country,
            );
          },
        );

        if (result.snapshot != null) {
          await stationsRepo.updateStationReading(result.snapshot!);
          await widgetSync.pushStationSnapshot(
            station: matchedStation,
            snapshot: result.snapshot,
            isOffline: result.isOffline,
          );
        }

        if (result.isOffline) {
          anyTransientFailure = true;
        }
      }

      return !anyTransientFailure;
    } catch (_) {
      return false;
    }
  }
}
