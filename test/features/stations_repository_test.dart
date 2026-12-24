import 'package:aquarius/core/api/waqi_api_client.dart';
import 'package:aquarius/core/errors/app_exception.dart';
import 'package:aquarius/features/air_quality/data/air_quality_repository.dart';
import 'package:aquarius/features/stations/data/stations_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('StationsRepository management', () {
    late InMemoryKeyValueStorage storage;
    late InMemoryTokenStorage tokenStorage;

    setUp(() {
      storage = InMemoryKeyValueStorage();
      tokenStorage = InMemoryTokenStorage('test_token');
    });

    WaqiApiClient buildMockClient(MockHandler handler) {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.waqi.info'));
      dio.httpClientAdapter = MockDioAdapter(handler);
      return WaqiApiClient(dio: dio);
    }

    test(
      'seeds Kragujevac (A377350) automatically as initial default station',
      () async {
        final repo = StationsRepository(
          apiClient: buildMockClient((_) async => MockDioAdapter.jsonBody({})),
          tokenStorage: tokenStorage,
          storage: storage,
        );

        final stations = await repo.loadSavedStations();
        final activeId = await repo.loadActiveStationId();

        expect(stations.length, 1);
        expect(stations.first.id, 'A377350');
        expect(stations.first.city, 'Kragujevac');
        expect(stations.first.locationName, 'Nikole Pašića');
        expect(stations.first.isDefault, isTrue);
        expect(activeId, 'A377350');
      },
    );

    test('validates before adding @14789, keeps A377350 and @14789 separate, renames, defaults, deletes', () async {
      final client = buildMockClient((options) async {
        if (options.path.contains('@14789')) {
          return MockDioAdapter.jsonBody({
            'status': 'ok',
            'data': {
              'aqi': 72,
              'city': {'name': 'Stari Grad, Beograd, Serbia'},
              'iaqi': {
                'pm25': {'v': 72},
                'pm10': {'v': 45},
              },
              'time': {'iso': '2026-12-18T12:00:00+01:00'},
            },
          });
        }
        return MockDioAdapter.jsonBody({
          'status': 'error',
          'data': 'Unknown station',
        });
      });

      final repo = StationsRepository(
        apiClient: client,
        tokenStorage: tokenStorage,
        storage: storage,
      );

      await repo.loadSavedStations();

      // Invalid station must NOT be saved
      await expectLater(
        () => repo.validateAndAddStation(rawStationId: '@999999'),
        throwsA(
          predicate<AppException>(
            (e) => e.type == AppErrorType.stationNotFound,
          ),
        ),
      );
      expect((await repo.loadSavedStations()).length, 1);

      // Valid @14789 station added with custom name
      final added = await repo.validateAndAddStation(
        rawStationId: '@14789',
        customName: 'Beograd Centar',
      );
      expect(added.stations.length, 2);
      expect(added.added.id, '@14789');
      expect(added.added.displayTitle, 'Beograd Centar');

      // Set default and rename
      final afterDefault = await repo.setDefaultStation('@14789');
      expect(
        afterDefault.firstWhere((s) => s.id == '@14789').isDefault,
        isTrue,
      );
      expect(
        afterDefault.firstWhere((s) => s.id == 'A377350').isDefault,
        isFalse,
      );

      final afterRename = await repo.renameStation('@14789', 'Novi naziv');
      expect(
        afterRename.firstWhere((s) => s.id == '@14789').displayTitle,
        'Novi naziv',
      );

      // Delete A377350 leaves @14789; cannot delete last station
      final afterDelete = await repo.deleteStation('A377350');
      expect(afterDelete.length, 1);
      expect(afterDelete.first.id, '@14789');

      final stillOne = await repo.deleteStation('@14789');
      expect(stillOne.length, 1);
    });
  });

  group('AirQualityRepository offline cache fallback', () {
    test('returns cached snapshot with isOffline=true instead of resetting AQI to 0', () async {
      final storage = InMemoryKeyValueStorage();
      final tokenStorage = InMemoryTokenStorage('token');
      var failNetwork = false;

      final dio = Dio(BaseOptions(baseUrl: 'https://api.waqi.info'));
      dio.httpClientAdapter = MockDioAdapter((options) async {
        if (failNetwork) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return MockDioAdapter.jsonBody({
          'status': 'ok',
          'data': {
            'aqi': 126,
            'iaqi': {
              'pm25': {'v': 126},
              'pm10': {'v': 84},
            },
            'time': {'iso': '2026-12-18T12:05:00+01:00'},
          },
        });
      });

      final repo = AirQualityRepository(
        apiClient: WaqiApiClient(dio: dio),
        tokenStorage: tokenStorage,
        storage: storage,
      );

      final online = await repo.fetchStation(stationId: 'A377350', force: true);
      expect(online.snapshot?.aqi, 126);
      expect(online.isOffline, isFalse);

      failNetwork = true;
      final offline = await repo.fetchStation(
        stationId: 'A377350',
        force: true,
      );
      expect(offline.isOffline, isTrue);
      expect(offline.fromCache, isTrue);
      expect(offline.snapshot?.aqi, 126);
    });
  });
}
