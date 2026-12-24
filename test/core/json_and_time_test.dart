import 'package:aquarius/core/api/waqi_api_client.dart';
import 'package:aquarius/core/errors/app_exception.dart';
import 'package:aquarius/core/utils/date_time_utils.dart';
import 'package:aquarius/features/air_quality/data/air_quality_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('AirQualitySnapshot JSON parsing', () {
    test('parses complete WAQI payload with numeric and string values', () {
      final data = <String, dynamic>{
        'aqi': '126',
        'idx': 377350,
        'dominentpol': 'pm25',
        'city': {
          'geo': [44.0128, 20.9114],
          'name': 'Nikole Pašića, Kragujevac, Serbia',
          'url': 'https://aqicn.org/station/@377350',
        },
        'iaqi': {
          'pm25': {'v': 126},
          'pm10': {'v': '84'},
          'co': {'v': 4.2},
          'no2': {'v': 18},
          'so2': {'v': '7.5'},
          'o3': {'v': 31},
          't': {'v': 14.3},
          'h': {'v': 62},
          'p': {'v': 1016},
          'w': {'v': 2.4},
        },
        'time': {
          's': '2026-12-18 12:05:00',
          'tz': '+01:00',
          'iso': '2026-12-18T12:05:00+01:00',
        },
        'attributions': [
          {'url': 'https://sepa.gov.rs/', 'name': 'SEPA Serbia'},
        ],
        'forecast': {
          'daily': {
            'pm25': [
              {'avg': 92, 'day': '2026-12-18', 'max': 130, 'min': 55},
            ],
          },
        },
      };

      final snapshot = AirQualitySnapshot.fromWaqiData(
        stationId: 'A377350',
        data: data,
        fetchedAtUtc: DateTime.utc(2026, 12, 18, 11, 10),
      );

      expect(snapshot.stationId, 'A377350');
      expect(snapshot.aqi, 126);
      expect(snapshot.pm25, 126);
      expect(snapshot.pm10, 84);
      expect(snapshot.co, 4.2);
      expect(snapshot.no2, 18.0);
      expect(snapshot.so2, 7.5);
      expect(snapshot.o3, 31.0);
      expect(snapshot.temperature, 14.3);
      expect(snapshot.humidity, 62.0);
      expect(snapshot.pressure, 1016.0);
      expect(snapshot.windSpeed, 2.4);
      expect(snapshot.dominantPollutant, 'pm25');
      expect(snapshot.stationName, 'Nikole Pašića, Kragujevac, Serbia');
      expect(snapshot.latitude, 44.0128);
      expect(snapshot.longitude, 20.9114);
      expect(snapshot.attributions.length, 1);
      expect(snapshot.attributions.first.name, 'SEPA Serbia');
      expect(snapshot.forecastDaily['pm25']?.first.avg, 92);
      expect(snapshot.measurementTimeUtc, DateTime.utc(2026, 12, 18, 11, 5));
    });

    test('handles missing fields, nulls, dashes and malformed values without substituting 0', () {
      final data = <String, dynamic>{
        'aqi': '-',
        'iaqi': {
          'pm25': {'v': null},
          'pm10': {'v': '-'},
          'co': {'v': 'invalid'},
          't': null,
        },
        'city': {
          'geo': ['not-a-num'],
        },
        'time': {},
      };

      final snapshot = AirQualitySnapshot.fromWaqiData(
        stationId: '@14789',
        data: data,
      );

      expect(snapshot.aqi, isNull);
      expect(snapshot.pm25, isNull);
      expect(snapshot.pm10, isNull);
      expect(snapshot.co, isNull);
      expect(snapshot.temperature, isNull);
      expect(snapshot.humidity, isNull);
      expect(snapshot.hasCoordinates, isFalse);
      expect(snapshot.measurementTimeUtc, isNull);
    });
  });

  group('DateTimeUtils timezone & staleness', () {
    test('parses time.s with positive and negative tz offsets into UTC', () {
      final belgrade = DateTimeUtils.parseWaqiMeasurementTime(
        s: '2026-12-18 12:05:00',
        tz: '+01:00',
      );
      expect(belgrade, DateTime.utc(2026, 12, 18, 11, 5));

      final newYork = DateTimeUtils.parseWaqiMeasurementTime(
        s: '2026-12-18 07:05:00',
        tz: '-05:00',
      );
      expect(newYork, DateTime.utc(2026, 12, 18, 12, 5));
    });

    test('detects measurements older than 2 hours as stale', () {
      final now = DateTime.utc(2026, 12, 18, 14, 0);
      final fresh = DateTime.utc(2026, 12, 18, 12, 30);
      final boundary = DateTime.utc(2026, 12, 18, 12, 0);
      final stale = DateTime.utc(2026, 12, 18, 11, 59);

      expect(DateTimeUtils.isMeasurementStale(fresh, nowUtc: now), isFalse);
      expect(DateTimeUtils.isMeasurementStale(boundary, nowUtc: now), isFalse);
      expect(DateTimeUtils.isMeasurementStale(stale, nowUtc: now), isTrue);
    });
  });

  group('WaqiApiClient error handling and token safety', () {
    test('maps invalid token, unknown station, malformed JSON and HTTP errors without leaking token', () async {
      const secretToken = 'super_secret_token_12345';

      Future<WaqiApiClient> clientWith(MockHandler handler) async {
        final dio = Dio(BaseOptions(baseUrl: 'https://api.waqi.info'));
        dio.httpClientAdapter = MockDioAdapter(handler);
        return WaqiApiClient(dio: dio);
      }

      final invalidClient = await clientWith(
        (_) async =>
            MockDioAdapter.jsonBody({'status': 'error', 'data': 'Invalid key'}),
      );
      await expectLater(
        () => invalidClient.fetchStationFeed(
          stationId: 'A377350',
          token: secretToken,
        ),
        throwsA(
          predicate<AppException>(
            (e) =>
                e.type == AppErrorType.invalidToken &&
                !e.toString().contains(secretToken),
          ),
        ),
      );

      final unknownClient = await clientWith(
        (_) async => MockDioAdapter.jsonBody({
          'status': 'error',
          'data': 'Unknown station',
        }),
      );
      await expectLater(
        () => unknownClient.fetchStationFeed(
          stationId: '@99999999',
          token: secretToken,
        ),
        throwsA(
          predicate<AppException>(
            (e) =>
                e.type == AppErrorType.stationNotFound &&
                !e.toString().contains(secretToken),
          ),
        ),
      );

      final malformedClient = await clientWith(
        (_) async => MockDioAdapter.jsonBody('unexpected_string'),
      );
      await expectLater(
        () => malformedClient.fetchStationFeed(
          stationId: 'A377350',
          token: secretToken,
        ),
        throwsA(
          predicate<AppException>(
            (e) => e.type == AppErrorType.invalidResponse,
          ),
        ),
      );

      final http500Client = await clientWith(
        (_) async =>
            MockDioAdapter.jsonBody({'error': 'fail'}, statusCode: 500),
      );
      await expectLater(
        () => http500Client.fetchStationFeed(
          stationId: 'A377350',
          token: secretToken,
        ),
        throwsA(
          predicate<AppException>(
            (e) =>
                e.type == AppErrorType.httpError &&
                e.statusCode == 500 &&
                !e.toString().contains(secretToken),
          ),
        ),
      );
    });

    test(
      'normalizes station IDs while keeping A377350 and @14789 distinct',
      () {
        expect(WaqiApiClient.normalizeStationId('A377350'), 'A377350');
        expect(WaqiApiClient.normalizeStationId('@14789'), '@14789');
        expect(WaqiApiClient.normalizeStationId('14789'), '@14789');
        expect(
          WaqiApiClient.normalizeStationId('A377350'),
          isNot(WaqiApiClient.normalizeStationId('@14789')),
        );
        expect(WaqiApiClient.normalizeStationId('bad/id?x=1'), isNull);
      },
    );
  });
}
