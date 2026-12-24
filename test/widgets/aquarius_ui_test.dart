import 'package:aquarius/app/theme/app_theme.dart';
import 'package:aquarius/core/errors/app_exception.dart';
import 'package:aquarius/features/air_quality/data/air_quality_models.dart';
import 'package:aquarius/features/air_quality/domain/air_quality_state.dart';
import 'package:aquarius/features/air_quality/presentation/air_quality_controller.dart';
import 'package:aquarius/features/air_quality/presentation/overview_screen.dart';
import 'package:aquarius/features/home_widget/data/widget_config_models.dart';
import 'package:aquarius/features/home_widget/presentation/widget_preview_card.dart';
import 'package:aquarius/features/stations/data/station_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAirQualityController extends AirQualityController {
  _FakeAirQualityController(this._initialState);

  final AirQualityState _initialState;

  @override
  AirQualityState build() => _initialState;

  void setTestState(AirQualityState next) {
    state = next;
  }

  @override
  Future<void> refresh({bool force = true}) async {}
}

void main() {
  Widget wrapWithApp(Widget child, {Brightness brightness = Brightness.light}) {
    return MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      home: child,
    );
  }

  AirQualitySnapshot makeSnapshot({
    String stationId = 'A377350',
    int aqi = 126,
    int pm25 = 126,
    int pm10 = 84,
    DateTime? measurementTimeUtc,
  }) {
    return AirQualitySnapshot(
      stationId: stationId,
      fetchedAtUtc: DateTime.now().toUtc(),
      aqi: aqi,
      pm25: pm25,
      pm10: pm10,
      measurementTimeUtc: measurementTimeUtc ?? DateTime.now().toUtc(),
      stationName: 'Nikole Pašića, Kragujevac, Serbia',
    );
  }

  group('OverviewScreen widget tests', () {
    testWidgets('shows skeleton while loading with no snapshot', (
      tester,
    ) async {
      final controller = _FakeAirQualityController(
        AirQualityState(
          activeStation: SavedStation.defaultKragujevac(),
          isLoading: true,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            airQualityControllerProvider.overrideWith(() => controller),
          ],
          child: wrapWithApp(
            OverviewScreen(onOpenSettings: () {}, onOpenStations: () {}),
          ),
        ),
      );

      expect(find.text('Aquarius'), findsOneWidget);
      expect(find.text('Kragujevac, Nikole Pašića'), findsOneWidget);
      expect(find.text('Klasifikacija kvaliteta vazduha (AQI)'), findsNothing);
    });

    testWidgets('shows error state when missing token and no snapshot', (
      tester,
    ) async {
      final controller = _FakeAirQualityController(
        AirQualityState(
          activeStation: SavedStation.defaultKragujevac(),
          isLoading: false,
          hasToken: false,
          error: AppException.missingToken(),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            airQualityControllerProvider.overrideWith(() => controller),
          ],
          child: wrapWithApp(
            OverviewScreen(onOpenSettings: () {}, onOpenStations: () {}),
          ),
        ),
      );

      expect(find.text('Potreban je WAQI API token'), findsOneWidget);
      expect(find.text('Unesi API token'), findsOneWidget);
      expect(find.text('Pokušaj ponovo'), findsOneWidget);
    });

    testWidgets(
      'shows loaded dashboard, offline banner, stale indicator, AQI color & station changes',
      (tester) async {
        final station1 = SavedStation.defaultKragujevac();
        final station2 = const SavedStation(
          id: '@14789',
          city: 'Beograd',
          locationName: 'Stari Grad',
        );

        final controller = _FakeAirQualityController(
          AirQualityState(
            activeStation: station1,
            snapshot: makeSnapshot(aqi: 126, pm25: 126, pm10: 84),
            isLoading: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              airQualityControllerProvider.overrideWith(() => controller),
            ],
            child: wrapWithApp(
              OverviewScreen(onOpenSettings: () {}, onOpenStations: () {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aquarius'), findsOneWidget);
        expect(find.text('Kragujevac, Nikole Pašića'), findsOneWidget);
        expect(find.text('126'), findsAtLeastNWidgets(2));
        expect(find.text('84'), findsOneWidget);
        // Must NOT label PM2.5 / PM10 as µg/m³
        expect(find.textContaining('µg/m³'), findsNothing);
        expect(
          find.text('Nezdrav za osetljive grupe'),
          findsAtLeastNWidgets(2),
        );
        expect(find.text('Dobar'), findsOneWidget);
        expect(find.text('Opasan'), findsOneWidget);

        // Switch to offline + stale (> 3 hours old) + AQI 35 (Dobar) + different station
        controller.setTestState(
          AirQualityState(
            activeStation: station2,
            snapshot: makeSnapshot(
              stationId: '@14789',
              aqi: 35,
              pm25: 35,
              pm10: 22,
              measurementTimeUtc: DateTime.now().toUtc().subtract(
                const Duration(hours: 3),
              ),
            ),
            isFromCache: true,
            error: AppException.networkUnavailable(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beograd, Stari Grad'), findsOneWidget);
        expect(
          find.text(
            'Nema internet konekcije. Prikazuju se poslednji sačuvani podaci.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Merenje je starije od 2 sata (potencijalno zastareli podaci).',
          ),
          findsOneWidget,
        );
        expect(find.text('35'), findsAtLeastNWidgets(2));
        expect(find.text('22'), findsOneWidget);
      },
    );
  });

  group('WidgetPreviewCard tests', () {
    testWidgets(
      'renders 4x2 and 2x2 previews in light/dark and toggles PM2.5/PM10',
      (tester) async {
        final station = SavedStation.defaultKragujevac();
        final snapshot = makeSnapshot(aqi: 126, pm25: 126, pm10: 84);

        await tester.pumpWidget(
          wrapWithApp(
            Scaffold(
              body: WidgetPreviewCard(
                config: const WidgetConfig(
                  size: WidgetSizeType.standard4x2,
                  theme: WidgetThemeOption.light,
                  showExtraParams: true,
                ),
                station: station,
                snapshot: snapshot,
              ),
            ),
          ),
        );

        expect(find.text('Kragujevac'), findsOneWidget);
        expect(find.text('Nikole Pašića'), findsOneWidget);
        expect(find.text('126'), findsAtLeastNWidgets(2));
        expect(find.text('PM2.5'), findsOneWidget);
        expect(find.text('PM10'), findsOneWidget);

        // Compact 2x2 with extra params hidden and dark theme
        await tester.pumpWidget(
          wrapWithApp(
            Scaffold(
              body: WidgetPreviewCard(
                config: const WidgetConfig(
                  size: WidgetSizeType.compact2x2,
                  theme: WidgetThemeOption.dark,
                  showExtraParams: false,
                ),
                station: station,
                snapshot: snapshot,
              ),
            ),
            brightness: Brightness.dark,
          ),
        );

        expect(find.text('Kragujevac'), findsOneWidget);
        expect(find.text('126'), findsOneWidget);
        expect(find.text('PM2.5'), findsNothing);
      },
    );
  });
}
