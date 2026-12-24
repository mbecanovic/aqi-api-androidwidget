/// Safe parsing helpers for WAQI JSON payloads that may contain nulls,
/// missing fields, `"-"`, numeric strings, or unexpected types.
class JsonParsers {
  JsonParsers._();

  static Map<String, dynamic>? asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  static List<dynamic>? asList(dynamic value) {
    if (value is List) return value;
    return null;
  }

  static String? asString(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || trimmed == '-') return null;
      return trimmed;
    }
    if (value is num || value is bool) {
      return value.toString();
    }
    return null;
  }

  /// Parses an int from `int`, `double` (rounded), or numeric `String`.
  /// Returns `null` for `"-"`, empty strings, `NaN`, or invalid inputs.
  static int? asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) {
      if (value.isNaN || value.isInfinite) return null;
      return value.round();
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || trimmed == '-' || trimmed.toLowerCase() == 'n/a') {
        return null;
      }
      final parsedInt = int.tryParse(trimmed);
      if (parsedInt != null) return parsedInt;
      final parsedDouble = double.tryParse(trimmed.replaceAll(',', '.'));
      if (parsedDouble != null &&
          !parsedDouble.isNaN &&
          !parsedDouble.isInfinite) {
        return parsedDouble.round();
      }
    }
    return null;
  }

  /// Parses a double from `num` or numeric `String`.
  static double? asDouble(dynamic value) {
    if (value == null) return null;
    if (value is int) return value.toDouble();
    if (value is double) {
      if (value.isNaN || value.isInfinite) return null;
      return value;
    }
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || trimmed == '-' || trimmed.toLowerCase() == 'n/a') {
        return null;
      }
      final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
      if (parsed != null && !parsed.isNaN && !parsed.isInfinite) {
        return parsed;
      }
    }
    return null;
  }

  /// Reads a `data.iaqi.<key>.v` measurement value safely.
  static double? parseIaqiValue(Map<String, dynamic>? iaqiMap, String key) {
    if (iaqiMap == null) return null;
    final entry = asMap(iaqiMap[key]);
    if (entry == null) return null;
    return asDouble(entry['v']);
  }

  /// Reads a `data.iaqi.<key>.v` integer AQI index safely.
  static int? parseIaqiInt(Map<String, dynamic>? iaqiMap, String key) {
    if (iaqiMap == null) return null;
    final entry = asMap(iaqiMap[key]);
    if (entry == null) return null;
    return asInt(entry['v']);
  }
}
