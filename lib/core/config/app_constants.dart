class AppConstants {
  AppConstants._();

  static const String appName = 'Aquarius';
  static const String appDescription = 'Praćenje kvaliteta vazduha';
  static const String appVersion = '1.0.0';

  static const String waqiBaseUrl = 'https://api.waqi.info';
  static const String waqiHomeUrl = 'https://aqicn.org/';
  static const String waqiApiDocsUrl = 'https://aqicn.org/api/';
  static const String waqiJsonDocsUrl = 'https://aqicn.org/json-api/doc/';

  static const String defaultStationId = 'A377350';
  static const String defaultStationCity = 'Kragujevac';
  static const String defaultStationLocation = 'Nikole Pašića';
  static const String defaultStationCountry = 'Srbija';
  static const String defaultStationDisplayName = 'Kragujevac, Nikole Pašića';
  static const String defaultStationUrl = 'https://aqicn.org/station/@377350';

  static const Duration apiTimeout = Duration(seconds: 15);
  static const Duration foregroundRefreshInterval = Duration(minutes: 5);
  static const Duration staleMeasurementThreshold = Duration(hours: 2);
  static const Duration searchDebounceDuration = Duration(milliseconds: 450);

  static const List<int> supportedBackgroundIntervalsMinutes = [15, 30, 60];
  static const int defaultBackgroundIntervalMinutes = 30;

  // Android Home Widget identifiers
  static const String androidPackageName = 'com.aquarius.airquality';
  static const String widget4x2AndroidName = 'AquariusStandardWidgetProvider';
  static const String widget2x2AndroidName = 'AquariusCompactWidgetProvider';
  static const String widget4x2QualifiedName =
      'com.aquarius.airquality.AquariusStandardWidgetProvider';
  static const String widget2x2QualifiedName =
      'com.aquarius.airquality.AquariusCompactWidgetProvider';
}
