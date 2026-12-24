import '../../../core/config/app_constants.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/json_parsers.dart';

class DataAttribution {
  const DataAttribution({required this.name, this.url, this.logo});

  final String name;
  final String? url;
  final String? logo;

  factory DataAttribution.fromJson(Map<String, dynamic> json) {
    return DataAttribution(
      name: JsonParsers.asString(json['name']) ?? 'WAQI',
      url: JsonParsers.asString(json['url']),
      logo: JsonParsers.asString(json['logo']),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    if (url != null) 'url': url,
    if (logo != null) 'logo': logo,
  };
}

class ForecastDay {
  const ForecastDay({required this.day, this.avg, this.min, this.max});

  final String day;
  final int? avg;
  final int? min;
  final int? max;

  factory ForecastDay.fromJson(Map<String, dynamic> json) {
    return ForecastDay(
      day: JsonParsers.asString(json['day']) ?? '',
      avg: JsonParsers.asInt(json['avg']),
      min: JsonParsers.asInt(json['min']),
      max: JsonParsers.asInt(json['max']),
    );
  }

  Map<String, dynamic> toJson() => {
    'day': day,
    if (avg != null) 'avg': avg,
    if (min != null) 'min': min,
    if (max != null) 'max': max,
  };
}

class AirQualitySnapshot {
  const AirQualitySnapshot({
    required this.stationId,
    required this.fetchedAtUtc,
    this.idx,
    this.aqi,
    this.pm25,
    this.pm10,
    this.co,
    this.no2,
    this.so2,
    this.o3,
    this.temperature,
    this.humidity,
    this.pressure,
    this.windSpeed,
    this.dominantPollutant,
    this.stationName,
    this.latitude,
    this.longitude,
    this.stationUrl,
    this.measurementTimeUtc,
    this.measurementTimeRaw,
    this.timezone,
    this.attributions = const [],
    this.forecastDaily = const {},
  });

  final String stationId;
  final DateTime fetchedAtUtc;
  final int? idx;
  final int? aqi;

  // Individual WAQI IAQI indices (NOT raw µg/m³ concentrations)
  final int? pm25;
  final int? pm10;
  final double? co;
  final double? no2;
  final double? so2;
  final double? o3;

  // Weather / environmental readings
  final double? temperature;
  final double? humidity;
  final double? pressure;
  final double? windSpeed;

  final String? dominantPollutant;
  final String? stationName;
  final double? latitude;
  final double? longitude;
  final String? stationUrl;
  final DateTime? measurementTimeUtc;
  final String? measurementTimeRaw;
  final String? timezone;
  final List<DataAttribution> attributions;
  final Map<String, List<ForecastDay>> forecastDaily;

  bool get isStale => DateTimeUtils.isMeasurementStale(measurementTimeUtc);

  bool isStaleAt(DateTime nowUtc) =>
      DateTimeUtils.isMeasurementStale(measurementTimeUtc, nowUtc: nowUtc);

  bool get hasCoordinates => latitude != null && longitude != null;

  bool get hasSecondaryPollutants =>
      co != null || no2 != null || so2 != null || o3 != null;

  bool get hasWeatherMetrics =>
      temperature != null ||
      humidity != null ||
      pressure != null ||
      windSpeed != null;

  String get effectiveStationUrl =>
      stationUrl ??
      (stationId == AppConstants.defaultStationId
          ? AppConstants.defaultStationUrl
          : '${AppConstants.waqiHomeUrl}station/$stationId');

  /// Parses the `data` object of a WAQI `/feed/...` response.
  factory AirQualitySnapshot.fromWaqiData({
    required String stationId,
    required Map<String, dynamic> data,
    DateTime? fetchedAtUtc,
  }) {
    final iaqi = JsonParsers.asMap(data['iaqi']);
    final city = JsonParsers.asMap(data['city']);
    final time = JsonParsers.asMap(data['time']);
    final forecast = JsonParsers.asMap(data['forecast']);
    final dailyRaw = JsonParsers.asMap(forecast?['daily']);

    double? lat;
    double? lng;
    final geoList = JsonParsers.asList(city?['geo']);
    if (geoList != null && geoList.length >= 2) {
      lat = JsonParsers.asDouble(geoList[0]);
      lng = JsonParsers.asDouble(geoList[1]);
    }

    final iso = JsonParsers.asString(time?['iso']);
    final s = JsonParsers.asString(time?['s']);
    final tz = JsonParsers.asString(time?['tz']);
    final measurementUtc = DateTimeUtils.parseWaqiMeasurementTime(
      iso: iso,
      s: s,
      tz: tz,
    );

    final attributionsList = <DataAttribution>[];
    final rawAttr = JsonParsers.asList(data['attributions']);
    if (rawAttr != null) {
      for (final item in rawAttr) {
        final map = JsonParsers.asMap(item);
        if (map != null) {
          attributionsList.add(DataAttribution.fromJson(map));
        }
      }
    }

    final parsedForecast = <String, List<ForecastDay>>{};
    if (dailyRaw != null) {
      for (final entry in dailyRaw.entries) {
        final items = JsonParsers.asList(entry.value);
        if (items == null) continue;
        final days = <ForecastDay>[];
        for (final rawDay in items) {
          final dayMap = JsonParsers.asMap(rawDay);
          if (dayMap != null) {
            final day = ForecastDay.fromJson(dayMap);
            if (day.day.isNotEmpty) {
              days.add(day);
            }
          }
        }
        if (days.isNotEmpty) {
          parsedForecast[entry.key] = days;
        }
      }
    }

    return AirQualitySnapshot(
      stationId: stationId,
      fetchedAtUtc: (fetchedAtUtc ?? DateTime.now()).toUtc(),
      idx: JsonParsers.asInt(data['idx']),
      aqi: JsonParsers.asInt(data['aqi']),
      pm25: JsonParsers.parseIaqiInt(iaqi, 'pm25'),
      pm10: JsonParsers.parseIaqiInt(iaqi, 'pm10'),
      co: JsonParsers.parseIaqiValue(iaqi, 'co'),
      no2: JsonParsers.parseIaqiValue(iaqi, 'no2'),
      so2: JsonParsers.parseIaqiValue(iaqi, 'so2'),
      o3: JsonParsers.parseIaqiValue(iaqi, 'o3'),
      temperature: JsonParsers.parseIaqiValue(iaqi, 't'),
      humidity: JsonParsers.parseIaqiValue(iaqi, 'h'),
      pressure: JsonParsers.parseIaqiValue(iaqi, 'p'),
      windSpeed: JsonParsers.parseIaqiValue(iaqi, 'w'),
      dominantPollutant: JsonParsers.asString(data['dominentpol']),
      stationName: JsonParsers.asString(city?['name']),
      latitude: lat,
      longitude: lng,
      stationUrl: JsonParsers.asString(city?['url']),
      measurementTimeUtc: measurementUtc,
      measurementTimeRaw: iso ?? s,
      timezone: tz,
      attributions: attributionsList,
      forecastDaily: parsedForecast,
    );
  }

  /// Deserializes a locally cached snapshot created by [toCacheJson].
  factory AirQualitySnapshot.fromCacheJson(Map<String, dynamic> json) {
    final forecastRaw = JsonParsers.asMap(json['forecastDaily']);
    final parsedForecast = <String, List<ForecastDay>>{};
    if (forecastRaw != null) {
      for (final entry in forecastRaw.entries) {
        final list = JsonParsers.asList(entry.value);
        if (list == null) continue;
        final days = list
            .map(JsonParsers.asMap)
            .whereType<Map<String, dynamic>>()
            .map(ForecastDay.fromJson)
            .where((d) => d.day.isNotEmpty)
            .toList();
        if (days.isNotEmpty) {
          parsedForecast[entry.key] = days;
        }
      }
    }

    final rawAttr = JsonParsers.asList(json['attributions']) ?? const [];
    final attributions = rawAttr
        .map(JsonParsers.asMap)
        .whereType<Map<String, dynamic>>()
        .map(DataAttribution.fromJson)
        .toList();

    final measurementIso = JsonParsers.asString(json['measurementTimeUtc']);
    final fetchedIso = JsonParsers.asString(json['fetchedAtUtc']);

    return AirQualitySnapshot(
      stationId: JsonParsers.asString(json['stationId']) ?? '',
      fetchedAtUtc:
          DateTime.tryParse(fetchedIso ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      idx: JsonParsers.asInt(json['idx']),
      aqi: JsonParsers.asInt(json['aqi']),
      pm25: JsonParsers.asInt(json['pm25']),
      pm10: JsonParsers.asInt(json['pm10']),
      co: JsonParsers.asDouble(json['co']),
      no2: JsonParsers.asDouble(json['no2']),
      so2: JsonParsers.asDouble(json['so2']),
      o3: JsonParsers.asDouble(json['o3']),
      temperature: JsonParsers.asDouble(json['temperature']),
      humidity: JsonParsers.asDouble(json['humidity']),
      pressure: JsonParsers.asDouble(json['pressure']),
      windSpeed: JsonParsers.asDouble(json['windSpeed']),
      dominantPollutant: JsonParsers.asString(json['dominantPollutant']),
      stationName: JsonParsers.asString(json['stationName']),
      latitude: JsonParsers.asDouble(json['latitude']),
      longitude: JsonParsers.asDouble(json['longitude']),
      stationUrl: JsonParsers.asString(json['stationUrl']),
      measurementTimeUtc: measurementIso != null
          ? DateTime.tryParse(measurementIso)?.toUtc()
          : null,
      measurementTimeRaw: JsonParsers.asString(json['measurementTimeRaw']),
      timezone: JsonParsers.asString(json['timezone']),
      attributions: attributions,
      forecastDaily: parsedForecast,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'stationId': stationId,
    'fetchedAtUtc': fetchedAtUtc.toUtc().toIso8601String(),
    if (idx != null) 'idx': idx,
    if (aqi != null) 'aqi': aqi,
    if (pm25 != null) 'pm25': pm25,
    if (pm10 != null) 'pm10': pm10,
    if (co != null) 'co': co,
    if (no2 != null) 'no2': no2,
    if (so2 != null) 'so2': so2,
    if (o3 != null) 'o3': o3,
    if (temperature != null) 'temperature': temperature,
    if (humidity != null) 'humidity': humidity,
    if (pressure != null) 'pressure': pressure,
    if (windSpeed != null) 'windSpeed': windSpeed,
    if (dominantPollutant != null) 'dominantPollutant': dominantPollutant,
    if (stationName != null) 'stationName': stationName,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (stationUrl != null) 'stationUrl': stationUrl,
    if (measurementTimeUtc != null)
      'measurementTimeUtc': measurementTimeUtc!.toUtc().toIso8601String(),
    if (measurementTimeRaw != null) 'measurementTimeRaw': measurementTimeRaw,
    if (timezone != null) 'timezone': timezone,
    'attributions': attributions.map((e) => e.toJson()).toList(),
    'forecastDaily': forecastDaily.map(
      (key, value) => MapEntry(key, value.map((d) => d.toJson()).toList()),
    ),
  };
}
