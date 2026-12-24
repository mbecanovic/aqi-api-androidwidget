import '../../../core/config/app_constants.dart';
import '../../../core/utils/json_parsers.dart';

class SavedStation {
  const SavedStation({
    required this.id,
    required this.city,
    required this.locationName,
    this.customName,
    this.country,
    this.stationUrl,
    this.lastAqi,
    this.lastUpdatedUtc,
    this.isDefault = false,
  });

  final String id;
  final String city;
  final String locationName;
  final String? customName;
  final String? country;
  final String? stationUrl;
  final int? lastAqi;
  final DateTime? lastUpdatedUtc;
  final bool isDefault;

  /// Primary display label shown in headers and station lists.
  String get displayTitle {
    if (customName != null && customName!.trim().isNotEmpty) {
      return customName!.trim();
    }
    if (locationName.trim().isNotEmpty &&
        locationName.trim().toLowerCase() != city.trim().toLowerCase()) {
      return '$city, $locationName';
    }
    return city;
  }

  /// Short city label for compact widget spaces.
  String get shortCity => city.trim().isNotEmpty ? city.trim() : displayTitle;

  /// Secondary street/station subtitle for 4x2 widget and cards.
  String get subtitleLocation {
    if (customName != null && customName!.trim().isNotEmpty) {
      return locationName.trim().isNotEmpty ? locationName : id;
    }
    if (locationName.trim().isNotEmpty &&
        locationName.trim().toLowerCase() != city.trim().toLowerCase()) {
      return locationName;
    }
    return country?.trim().isNotEmpty == true ? country! : id;
  }

  String get effectiveUrl {
    if (stationUrl != null && stationUrl!.trim().isNotEmpty) {
      return stationUrl!;
    }
    if (id == AppConstants.defaultStationId) {
      return AppConstants.defaultStationUrl;
    }
    return '${AppConstants.waqiHomeUrl}station/$id';
  }

  SavedStation copyWith({
    String? id,
    String? city,
    String? locationName,
    String? customName,
    bool clearCustomName = false,
    String? country,
    String? stationUrl,
    int? lastAqi,
    DateTime? lastUpdatedUtc,
    bool? isDefault,
  }) {
    return SavedStation(
      id: id ?? this.id,
      city: city ?? this.city,
      locationName: locationName ?? this.locationName,
      customName: clearCustomName ? null : (customName ?? this.customName),
      country: country ?? this.country,
      stationUrl: stationUrl ?? this.stationUrl,
      lastAqi: lastAqi ?? this.lastAqi,
      lastUpdatedUtc: lastUpdatedUtc ?? this.lastUpdatedUtc,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory SavedStation.defaultKragujevac() => const SavedStation(
    id: AppConstants.defaultStationId,
    city: AppConstants.defaultStationCity,
    locationName: AppConstants.defaultStationLocation,
    country: AppConstants.defaultStationCountry,
    stationUrl: AppConstants.defaultStationUrl,
    isDefault: true,
  );

  factory SavedStation.fromJson(Map<String, dynamic> json) {
    final updatedRaw = JsonParsers.asString(json['lastUpdatedUtc']);
    return SavedStation(
      id: JsonParsers.asString(json['id']) ?? AppConstants.defaultStationId,
      city: JsonParsers.asString(json['city']) ?? 'Nepoznat grad',
      locationName: JsonParsers.asString(json['locationName']) ?? '',
      customName: JsonParsers.asString(json['customName']),
      country: JsonParsers.asString(json['country']),
      stationUrl: JsonParsers.asString(json['stationUrl']),
      lastAqi: JsonParsers.asInt(json['lastAqi']),
      lastUpdatedUtc: updatedRaw != null
          ? DateTime.tryParse(updatedRaw)?.toUtc()
          : null,
      isDefault: json['isDefault'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'city': city,
    'locationName': locationName,
    if (customName != null) 'customName': customName,
    if (country != null) 'country': country,
    if (stationUrl != null) 'stationUrl': stationUrl,
    if (lastAqi != null) 'lastAqi': lastAqi,
    if (lastUpdatedUtc != null)
      'lastUpdatedUtc': lastUpdatedUtc!.toUtc().toIso8601String(),
    'isDefault': isDefault,
  };

  /// Splits WAQI `city.name` (e.g. `"Nikole Pašića, Kragujevac, Serbia"`)
  /// into city, location, and country components cleanly.
  static ({String city, String location, String? country}) parseCityNameParts(
    String rawName,
  ) {
    final parts = rawName
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return (city: 'Merna stanica', location: '', country: null);
    }
    if (parts.length == 1) {
      return (city: parts[0], location: '', country: null);
    }
    if (parts.length == 2) {
      return (city: parts[1], location: parts[0], country: null);
    }
    return (
      city: parts[parts.length - 2],
      location: parts.take(parts.length - 2).join(', '),
      country: parts.last,
    );
  }
}

class StationSearchResult {
  const StationSearchResult({
    required this.stationId,
    required this.name,
    this.aqi,
    this.stationUrl,
    this.measurementTimeRaw,
  });

  final String stationId;
  final String name;
  final int? aqi;
  final String? stationUrl;
  final String? measurementTimeRaw;

  factory StationSearchResult.fromWaqiSearchItem(Map<String, dynamic> json) {
    final stationMap = JsonParsers.asMap(json['station']);
    final timeMap = JsonParsers.asMap(json['time']);
    final uid = JsonParsers.asInt(json['uid']);
    final rawId = uid != null
        ? '@$uid'
        : (JsonParsers.asString(json['uid']) ?? '');

    return StationSearchResult(
      stationId: rawId,
      name: JsonParsers.asString(stationMap?['name']) ?? 'Stanica $rawId',
      aqi: JsonParsers.asInt(json['aqi']),
      stationUrl: JsonParsers.asString(stationMap?['url']),
      measurementTimeRaw: JsonParsers.asString(timeMap?['stime']),
    );
  }
}
