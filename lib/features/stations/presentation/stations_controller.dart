import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../shared/services/app_providers.dart';
import '../../air_quality/data/air_quality_models.dart';
import '../data/station_models.dart';
import '../domain/stations_state.dart';

class StationsController extends AsyncNotifier<StationsState> {
  Timer? _searchDebounce;

  @override
  Future<StationsState> build() async {
    ref.onDispose(() => _searchDebounce?.cancel());

    final repo = ref.read(stationsRepositoryProvider);
    final stations = await repo.loadSavedStations();
    final activeId = await repo.loadActiveStationId();

    await ref.read(homeWidgetSyncServiceProvider).syncStationsSummary(stations);

    return StationsState(stations: stations, activeStationId: activeId);
  }

  Future<void> selectStation(String stationId) async {
    final current = state.value;
    if (current == null) return;
    if (!current.stations.any((s) => s.id == stationId)) return;

    await ref.read(stationsRepositoryProvider).setActiveStationId(stationId);
    state = AsyncData(current.copyWith(activeStationId: stationId));
  }

  Future<void> setDefaultStation(String stationId) async {
    final current = state.value;
    if (current == null) return;

    final updated = await ref
        .read(stationsRepositoryProvider)
        .setDefaultStation(stationId);
    if (!ref.mounted) return;
    state = AsyncData(current.copyWith(stations: updated));
    await ref.read(homeWidgetSyncServiceProvider).syncStationsSummary(updated);
  }

  Future<void> renameStation(String stationId, String? customName) async {
    final current = state.value;
    if (current == null) return;

    final updated = await ref
        .read(stationsRepositoryProvider)
        .renameStation(stationId, customName);
    if (!ref.mounted) return;
    state = AsyncData(current.copyWith(stations: updated));
    await ref.read(homeWidgetSyncServiceProvider).syncStationsSummary(updated);
  }

  Future<SavedStation> addStationById({
    required String stationId,
    String? customName,
    bool selectAfterAdd = true,
  }) async {
    final current =
        state.value ??
        StationsState(
          stations: [SavedStation.defaultKragujevac()],
          activeStationId: SavedStation.defaultKragujevac().id,
        );

    state = AsyncData(current.copyWith(isAdding: true));
    try {
      final result = await ref
          .read(stationsRepositoryProvider)
          .validateAndAddStation(
            rawStationId: stationId,
            customName: customName,
          );
      if (selectAfterAdd) {
        await ref
            .read(stationsRepositoryProvider)
            .setActiveStationId(result.added.id);
      }

      final widgetSync = ref.read(homeWidgetSyncServiceProvider);
      await widgetSync.syncStationsSummary(result.stations);
      await widgetSync.pushStationSnapshot(
        station: result.added,
        snapshot: result.snapshot,
        isOffline: false,
      );

      if (ref.mounted) {
        state = AsyncData(
          current.copyWith(
            stations: result.stations,
            activeStationId: selectAfterAdd
                ? result.added.id
                : current.activeStationId,
            isAdding: false,
          ),
        );
      }
      return result.added;
    } catch (e) {
      if (ref.mounted) {
        state = AsyncData(current.copyWith(isAdding: false));
      }
      rethrow;
    }
  }

  Future<void> deleteStation(String stationId) async {
    final current = state.value;
    if (current == null) return;

    final repo = ref.read(stationsRepositoryProvider);
    final updated = await repo.deleteStation(stationId);
    final newActiveId = await repo.loadActiveStationId();
    if (!ref.mounted) return;

    state = AsyncData(
      current.copyWith(stations: updated, activeStationId: newActiveId),
    );
    await ref.read(homeWidgetSyncServiceProvider).syncStationsSummary(updated);
  }

  Future<void> updateReading(AirQualitySnapshot snapshot) async {
    final current = state.value;
    if (current == null) return;
    final updated = await ref
        .read(stationsRepositoryProvider)
        .updateStationReading(snapshot);
    if (!ref.mounted) return;
    state = AsyncData(current.copyWith(stations: updated));
  }

  Future<void> reloadAfterReset() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(stationsRepositoryProvider);
      final stations = await repo.loadSavedStations();
      final activeId = await repo.loadActiveStationId();
      return StationsState(stations: stations, activeStationId: activeId);
    });
  }

  void searchWithDebounce(String query, Duration delay) {
    _searchDebounce?.cancel();
    final trimmed = query.trim();
    final current = state.value;
    if (current == null) return;

    if (trimmed.isEmpty) {
      state = AsyncData(
        current.copyWith(
          searchResults: const [],
          isSearching: false,
          clearSearchError: true,
        ),
      );
      return;
    }

    state = AsyncData(
      current.copyWith(isSearching: true, clearSearchError: true),
    );

    _searchDebounce = Timer(delay, () => _executeSearch(trimmed));
  }

  Future<void> _executeSearch(String keyword) async {
    try {
      final results = await ref
          .read(stationsRepositoryProvider)
          .searchStations(keyword);
      if (!ref.mounted) return;
      final current = state.value;
      if (current == null) return;
      state = AsyncData(
        current.copyWith(
          searchResults: results,
          isSearching: false,
          clearSearchError: true,
        ),
      );
    } on AppException catch (e) {
      if (!ref.mounted) return;
      final current = state.value;
      if (current == null) return;
      state = AsyncData(
        current.copyWith(isSearching: false, searchError: e.message),
      );
    } catch (_) {
      if (!ref.mounted) return;
      final current = state.value;
      if (current == null) return;
      state = AsyncData(
        current.copyWith(
          isSearching: false,
          searchError: 'Pretraga stanica nije uspela.',
        ),
      );
    }
  }
}

final stationsControllerProvider =
    AsyncNotifierProvider<StationsController, StationsState>(
      StationsController.new,
    );
