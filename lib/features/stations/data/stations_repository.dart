import 'dart:convert';

import '../../../core/api/waqi_api_client.dart';
import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../../core/utils/json_parsers.dart';
import '../../air_quality/data/air_quality_models.dart';
import 'station_models.dart';

class StationsRepository {
  StationsRepository({
    required WaqiApiClient apiClient,
    required TokenStorage tokenStorage,
    required KeyValueStorage storage,
  }) {
    _apiClient = apiClient;
    _tokenStorage = tokenStorage;
    _storage = storage;
  }

  late final WaqiApiClient _apiClient;
  late final TokenStorage _tokenStorage;
  late final KeyValueStorage _storage;

  /// Loads saved stations, automatically seeding Kragujevac (A377350)
  /// as the initial default station if none exist yet.
  Future<List<SavedStation>> loadSavedStations() async {
    final raw = await _storage.getString(StorageKeys.savedStations);
    if (raw == null || raw.trim().isEmpty) {
      final seeded = [SavedStation.defaultKragujevac()];
      await _persistStations(seeded);
      await _storage.setString(
        StorageKeys.activeStationId,
        AppConstants.defaultStationId,
      );
      await _storage.setString(
        StorageKeys.defaultStationId,
        AppConstants.defaultStationId,
      );
      return seeded;
    }

    try {
      final decoded = jsonDecode(raw);
      final list = JsonParsers.asList(decoded);
      if (list == null || list.isEmpty) {
        final seeded = [SavedStation.defaultKragujevac()];
        await _persistStations(seeded);
        return seeded;
      }
      final stations = list
          .map(JsonParsers.asMap)
          .whereType<Map<String, dynamic>>()
          .map(SavedStation.fromJson)
          .toList();
      if (stations.isEmpty) {
        final seeded = [SavedStation.defaultKragujevac()];
        await _persistStations(seeded);
        return seeded;
      }
      return stations;
    } catch (_) {
      final seeded = [SavedStation.defaultKragujevac()];
      await _persistStations(seeded);
      return seeded;
    }
  }

  Future<String> loadActiveStationId() async {
    final stations = await loadSavedStations();
    final stored = await _storage.getString(StorageKeys.activeStationId);
    if (stored != null && stations.any((s) => s.id == stored)) {
      return stored;
    }
    final defaultStation = stations.firstWhere(
      (s) => s.isDefault,
      orElse: () => stations.first,
    );
    await _storage.setString(StorageKeys.activeStationId, defaultStation.id);
    return defaultStation.id;
  }

  Future<void> setActiveStationId(String stationId) async {
    await _storage.setString(StorageKeys.activeStationId, stationId);
  }

  Future<List<SavedStation>> setDefaultStation(String stationId) async {
    final stations = await loadSavedStations();
    final updated = stations
        .map((s) => s.copyWith(isDefault: s.id == stationId))
        .toList();
    await _persistStations(updated);
    await _storage.setString(StorageKeys.defaultStationId, stationId);
    return updated;
  }

  Future<List<SavedStation>> renameStation(
    String stationId,
    String? customName,
  ) async {
    final stations = await loadSavedStations();
    final trimmed = customName?.trim();
    final updated = stations.map((s) {
      if (s.id != stationId) return s;
      return trimmed == null || trimmed.isEmpty
          ? s.copyWith(clearCustomName: true)
          : s.copyWith(customName: trimmed);
    }).toList();
    await _persistStations(updated);
    return updated;
  }

  /// Validates the station against WAQI feed API before saving it.
  /// Returns the updated station list and the freshly fetched snapshot.
  Future<
    ({
      List<SavedStation> stations,
      SavedStation added,
      AirQualitySnapshot snapshot,
    })
  >
  validateAndAddStation({
    required String rawStationId,
    String? customName,
  }) async {
    final normalizedId = WaqiApiClient.normalizeStationId(rawStationId);
    if (normalizedId == null) {
      throw AppException.stationNotFound();
    }

    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw AppException.missingToken();
    }

    final snapshot = await _apiClient.fetchStationFeed(
      stationId: normalizedId,
      token: token,
    );

    final parts = SavedStation.parseCityNameParts(
      snapshot.stationName ?? 'Stanica $normalizedId',
    );
    final trimmedCustom = customName?.trim();
    final stations = await loadSavedStations();
    final existingIndex = stations.indexWhere((s) => s.id == normalizedId);

    final newStation = SavedStation(
      id: normalizedId,
      city: parts.city,
      locationName: parts.location,
      country: parts.country,
      customName: trimmedCustom != null && trimmedCustom.isNotEmpty
          ? trimmedCustom
          : null,
      stationUrl: snapshot.effectiveStationUrl,
      lastAqi: snapshot.aqi,
      lastUpdatedUtc: snapshot.measurementTimeUtc ?? snapshot.fetchedAtUtc,
      isDefault: existingIndex >= 0 ? stations[existingIndex].isDefault : false,
    );

    final updated = [...stations];
    if (existingIndex >= 0) {
      updated[existingIndex] = newStation;
    } else {
      updated.add(newStation);
    }

    await _persistStations(updated);
    await _storage.setString(
      StorageKeys.snapshotKey(normalizedId),
      jsonEncode(snapshot.toCacheJson()),
    );

    return (stations: updated, added: newStation, snapshot: snapshot);
  }

  Future<List<SavedStation>> updateStationReading(
    AirQualitySnapshot snapshot,
  ) async {
    final stations = await loadSavedStations();
    var changed = false;
    final updated = stations.map((s) {
      if (s.id != snapshot.stationId) return s;
      changed = true;
      return s.copyWith(
        lastAqi: snapshot.aqi,
        lastUpdatedUtc: snapshot.measurementTimeUtc ?? snapshot.fetchedAtUtc,
        stationUrl: snapshot.stationUrl ?? s.stationUrl,
      );
    }).toList();
    if (changed) {
      await _persistStations(updated);
    }
    return updated;
  }

  Future<List<SavedStation>> deleteStation(String stationId) async {
    final stations = await loadSavedStations();
    if (stations.length <= 1) {
      return stations;
    }
    final filtered = stations.where((s) => s.id != stationId).toList();
    if (filtered.isEmpty) return stations;

    if (!filtered.any((s) => s.isDefault)) {
      filtered[0] = filtered[0].copyWith(isDefault: true);
      await _storage.setString(StorageKeys.defaultStationId, filtered[0].id);
    }

    final activeId = await _storage.getString(StorageKeys.activeStationId);
    if (activeId == stationId) {
      final fallback = filtered.firstWhere(
        (s) => s.isDefault,
        orElse: () => filtered.first,
      );
      await _storage.setString(StorageKeys.activeStationId, fallback.id);
    }

    await _persistStations(filtered);
    await _storage.remove(StorageKeys.snapshotKey(stationId));
    return filtered;
  }

  Future<List<StationSearchResult>> searchStations(String keyword) async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw AppException.missingToken();
    }
    return _apiClient.searchStations(keyword: keyword, token: token);
  }

  Future<void> _persistStations(List<SavedStation> stations) async {
    final encoded = jsonEncode(stations.map((s) => s.toJson()).toList());
    await _storage.setString(StorageKeys.savedStations, encoded);
  }
}
