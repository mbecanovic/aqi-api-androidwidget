import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/services/app_providers.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../stations/data/station_models.dart';
import '../../stations/presentation/stations_controller.dart';
import '../domain/air_quality_state.dart';

class AirQualityController extends Notifier<AirQualityState> {
  Timer? _foregroundTimer;
  bool _isForegroundActive = true;
  String? _lastLoadedStationId;

  @override
  AirQualityState build() {
    ref.onDispose(() {
      _foregroundTimer?.cancel();
      _foregroundTimer = null;
    });

    final stationsAsync = ref.watch(stationsControllerProvider);
    final settingsAsync = ref.watch(settingsControllerProvider);

    final activeStation =
        stationsAsync.value?.activeStation ?? SavedStation.defaultKragujevac();
    final hasToken = settingsAsync.value?.hasToken ?? false;

    final stationChanged = _lastLoadedStationId != activeStation.id;
    _lastLoadedStationId = activeStation.id;

    if (stationChanged) {
      Future.microtask(() => _loadStationAndRefresh(activeStation, hasToken));
    }

    _ensureForegroundTimer();

    return AirQualityState(
      activeStation: activeStation,
      isLoading: true,
      hasToken: hasToken,
    );
  }

  void setForegroundActive(bool active) {
    final wasInactive = !_isForegroundActive;
    _isForegroundActive = active;
    if (active) {
      _ensureForegroundTimer();
      if (wasInactive) {
        refresh(force: false);
      }
    } else {
      _foregroundTimer?.cancel();
      _foregroundTimer = null;
    }
  }

  void _ensureForegroundTimer() {
    _foregroundTimer?.cancel();
    if (!_isForegroundActive) return;
    _foregroundTimer = Timer.periodic(AppConstants.foregroundRefreshInterval, (
      _,
    ) {
      if (_isForegroundActive) {
        refresh(force: false);
      }
    });
  }

  Future<void> _loadStationAndRefresh(
    SavedStation station,
    bool hasToken,
  ) async {
    if (!ref.mounted) return;
    final repo = ref.read(airQualityRepositoryProvider);
    final cached = await repo.loadCachedSnapshot(station.id);
    if (!ref.mounted) return;

    state = AirQualityState(
      activeStation: station,
      snapshot: cached,
      isLoading: cached == null && hasToken,
      isRefreshing: cached != null && hasToken,
      isFromCache: cached != null,
      hasToken: hasToken,
      error: hasToken ? null : AppException.missingToken(),
    );

    if (hasToken) {
      await refresh(force: true);
    }
  }

  Future<void> refresh({bool force = true}) async {
    if (!ref.mounted) return;
    final station = state.activeStation;
    final token = await ref.read(tokenStorageProvider).readToken();
    final hasToken = token != null && token.isNotEmpty;

    if (!ref.mounted) return;
    if (!hasToken) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        hasToken: false,
        error: AppException.missingToken(),
      );
      return;
    }

    state = state.copyWith(
      isLoading: state.snapshot == null,
      isRefreshing: state.snapshot != null,
      hasToken: true,
      clearError: true,
    );

    final result = await ref
        .read(airQualityRepositoryProvider)
        .fetchStation(stationId: station.id, force: force);
    if (!ref.mounted) return;

    final resolvedSnapshot = result.snapshot ?? state.snapshot;
    if (resolvedSnapshot != null && !result.fromCache) {
      await ref
          .read(stationsControllerProvider.notifier)
          .updateReading(resolvedSnapshot);
    }

    await ref
        .read(homeWidgetSyncServiceProvider)
        .pushStationSnapshot(
          station: station,
          snapshot: resolvedSnapshot,
          isOffline: result.isOffline,
        );

    if (!ref.mounted) return;
    state = state.copyWith(
      snapshot: resolvedSnapshot,
      isLoading: false,
      isRefreshing: false,
      isFromCache: result.fromCache,
      error: result.error,
      clearError: result.error == null,
      hasToken: result.error?.type != AppErrorType.missingToken,
    );
  }
}

final airQualityControllerProvider =
    NotifierProvider<AirQualityController, AirQualityState>(
      AirQualityController.new,
    );
