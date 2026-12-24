import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/config/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/json_parsers.dart';
import '../../features/air_quality/data/air_quality_models.dart';
import '../../features/stations/data/station_models.dart';

/// Client for the official WAQI JSON API (`https://api.waqi.info`).
/// All requests enforce HTTPS, timeouts, bounded retries, and never expose
/// the API token in exceptions or logs.
class WaqiApiClient {
  WaqiApiClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConstants.waqiBaseUrl,
              connectTimeout: AppConstants.apiTimeout,
              receiveTimeout: AppConstants.apiTimeout,
              sendTimeout: AppConstants.apiTimeout,
              responseType: ResponseType.json,
              headers: const {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

  static final RegExp _validStationIdPattern = RegExp(r'^[A-Za-z0-9@._-]+$');

  /// Validates and normalizes station identifiers such as `A377350` or `@14789`.
  /// Numeric-only IDs like `14789` are normalized to `@14789` per WAQI feed spec.
  /// `A377350` and `@14789` are always kept strictly distinct.
  static String? normalizeStationId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    if (!_validStationIdPattern.hasMatch(trimmed)) return null;
    if (RegExp(r'^\d+$').hasMatch(trimmed)) {
      return '@$trimmed';
    }
    return trimmed;
  }

  Future<AirQualitySnapshot> fetchStationFeed({
    required String stationId,
    required String token,
  }) async {
    final normalizedId = normalizeStationId(stationId);
    if (normalizedId == null) {
      throw AppException.stationNotFound();
    }
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) {
      throw AppException.missingToken();
    }

    final responseData = await _executeWithRetry(
      () => _dio.get<dynamic>(
        '/feed/$normalizedId/',
        queryParameters: {'token': cleanToken},
      ),
    );

    final map = JsonParsers.asMap(responseData);
    if (map == null) {
      throw AppException.invalidResponse();
    }

    final status = JsonParsers.asString(map['status'])?.toLowerCase();
    if (status == 'ok') {
      final dataMap = JsonParsers.asMap(map['data']);
      if (dataMap == null) {
        throw AppException.invalidResponse();
      }
      return AirQualitySnapshot.fromWaqiData(
        stationId: normalizedId,
        data: dataMap,
      );
    }

    if (status == 'error') {
      final errMessage = JsonParsers.asString(map['data']);
      throw AppException.apiError(errMessage);
    }

    throw AppException.invalidResponse();
  }

  Future<List<StationSearchResult>> searchStations({
    required String keyword,
    required String token,
  }) async {
    final cleanKeyword = keyword.trim();
    if (cleanKeyword.isEmpty) return const [];

    final cleanToken = token.trim();
    if (cleanToken.isEmpty) {
      throw AppException.missingToken();
    }

    final responseData = await _executeWithRetry(
      () => _dio.get<dynamic>(
        '/search/',
        queryParameters: {'keyword': cleanKeyword, 'token': cleanToken},
      ),
    );

    final map = JsonParsers.asMap(responseData);
    if (map == null) {
      throw AppException.invalidResponse();
    }

    final status = JsonParsers.asString(map['status'])?.toLowerCase();
    if (status == 'error') {
      throw AppException.apiError(JsonParsers.asString(map['data']));
    }
    if (status != 'ok') {
      throw AppException.invalidResponse();
    }

    final items = JsonParsers.asList(map['data']);
    if (items == null) return const [];

    return items
        .map(JsonParsers.asMap)
        .whereType<Map<String, dynamic>>()
        .map(StationSearchResult.fromWaqiSearchItem)
        .where((item) => item.stationId.isNotEmpty)
        .toList();
  }

  /// Validates the token by querying the default Kragujevac feed endpoint.
  Future<void> validateToken(String token) async {
    await fetchStationFeed(
      stationId: AppConstants.defaultStationId,
      token: token,
    );
  }

  Future<dynamic> _executeWithRetry(
    Future<Response<dynamic>> Function() request, {
    int maxAttempts = 2,
  }) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await request();
        final statusCode = response.statusCode ?? 200;
        if (statusCode < 200 || statusCode >= 300) {
          throw AppException.httpError(statusCode);
        }
        return response.data;
      } on AppException {
        rethrow;
      } on DioException catch (e) {
        final mapped = _mapDioException(e);
        final isTransient =
            mapped.type == AppErrorType.timeout ||
            mapped.type == AppErrorType.networkUnavailable;
        if (!isTransient || attempt == maxAttempts) {
          throw mapped;
        }
        await Future<void>.delayed(Duration(milliseconds: 350 * attempt));
      } catch (_) {
        throw AppException.invalidResponse();
      }
    }
    throw AppException.invalidResponse();
  }

  AppException _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return AppException.timeout();
      case DioExceptionType.connectionError:
        return AppException.networkUnavailable();
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 401 || code == 403) {
          return AppException.invalidToken();
        }
        return AppException.httpError(code);
      case DioExceptionType.cancel:
        return const AppException(
          type: AppErrorType.unknown,
          message: 'Zahtev je prekinut.',
        );
      case DioExceptionType.badCertificate:
        return const AppException(
          type: AppErrorType.httpError,
          message: 'Bezbednosna provera servera (HTTPS) nije uspela.',
        );
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return AppException.networkUnavailable();
        }
        return AppException.networkUnavailable();
    }
  }
}
