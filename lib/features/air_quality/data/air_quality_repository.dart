import 'dart:async';
import 'dart:convert';

import '../../../core/api/waqi_api_client.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_token_storage.dart';
import '../../../core/utils/json_parsers.dart';
import 'air_quality_models.dart';

class AirQualityFetchResult {
  const AirQualityFetchResult({
    required this.snapshot,
    required this.fromCache,
    this.error,
  });

  final AirQualitySnapshot? snapshot;
  final bool fromCache;
  final AppException? error;

  bool get isOffline =>
      error?.type == AppErrorType.networkUnavailable ||
      error?.type == AppErrorType.timeout;
}

/// Coordinates WAQI API fetching, snapshot caching per station, and
/// deduplication of concurrent requests for the same station ID.
class AirQualityRepository {
  AirQualityRepository({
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

  final Map<String, Future<AirQualitySnapshot>> _inFlightRequests = {};

  Future<AirQualitySnapshot?> loadCachedSnapshot(String stationId) async {
    final normalized = WaqiApiClient.normalizeStationId(stationId) ?? stationId;
    final raw = await _storage.getString(StorageKeys.snapshotKey(normalized));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      final map = JsonParsers.asMap(decoded);
      if (map == null) return null;
      return AirQualitySnapshot.fromCacheJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedSnapshot(AirQualitySnapshot snapshot) async {
    final encoded = jsonEncode(snapshot.toCacheJson());
    await _storage.setString(
      StorageKeys.snapshotKey(snapshot.stationId),
      encoded,
    );
  }

  /// Fetches live data for [stationId]. If [force] is false, skips network
  /// calls triggered within [dedupWindow] of the last successful/attempted fetch.
  /// On network failure or timeout, returns the last cached snapshot if present.
  Future<AirQualityFetchResult> fetchStation({
    required String stationId,
    bool force = true,
    Duration dedupWindow = const Duration(seconds: 20),
  }) async {
    final normalized = WaqiApiClient.normalizeStationId(stationId);
    if (normalized == null) {
      return AirQualityFetchResult(
        snapshot: null,
        fromCache: false,
        error: AppException.stationNotFound(),
      );
    }

    final cached = await loadCachedSnapshot(normalized);
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      return AirQualityFetchResult(
        snapshot: cached,
        fromCache: cached != null,
        error: AppException.missingToken(),
      );
    }

    if (!force && cached != null) {
      final guardMs = await _storage.getInt(
        StorageKeys.fetchGuardKey(normalized),
      );
      if (guardMs != null) {
        final elapsed = DateTime.now().toUtc().millisecondsSinceEpoch - guardMs;
        if (elapsed >= 0 && elapsed < dedupWindow.inMilliseconds) {
          return AirQualityFetchResult(snapshot: cached, fromCache: true);
        }
      }
    }

    try {
      await _storage.setInt(
        StorageKeys.fetchGuardKey(normalized),
        DateTime.now().toUtc().millisecondsSinceEpoch,
      );

      final inFlight = _inFlightRequests[normalized];
      final Future<AirQualitySnapshot> requestFuture;
      if (inFlight != null) {
        requestFuture = inFlight;
      } else {
        requestFuture = _apiClient.fetchStationFeed(
          stationId: normalized,
          token: token,
        );
        _inFlightRequests[normalized] = requestFuture;
      }

      final fresh = await requestFuture;
      await saveCachedSnapshot(fresh);
      return AirQualityFetchResult(snapshot: fresh, fromCache: false);
    } on AppException catch (e) {
      return AirQualityFetchResult(
        snapshot: cached,
        fromCache: cached != null,
        error: e,
      );
    } catch (_) {
      return AirQualityFetchResult(
        snapshot: cached,
        fromCache: cached != null,
        error: AppException.invalidResponse(),
      );
    } finally {
      _inFlightRequests.remove(normalized);
    }
  }
}
