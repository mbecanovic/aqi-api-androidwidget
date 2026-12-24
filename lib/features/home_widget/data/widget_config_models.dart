import '../../../core/config/app_constants.dart';
import '../../../core/utils/json_parsers.dart';

enum WidgetSizeType {
  compact2x2('2×2 Kompaktni', '2x2'),
  standard4x2('4×2 Standardni', '4x2');

  const WidgetSizeType(this.label, this.storageValue);

  final String label;
  final String storageValue;

  static WidgetSizeType fromStorage(String? value) {
    return value == '2x2'
        ? WidgetSizeType.compact2x2
        : WidgetSizeType.standard4x2;
  }
}

enum WidgetThemeOption {
  light('Svetla', 'light'),
  dark('Tamna', 'dark'),
  system('Sistemska', 'system');

  const WidgetThemeOption(this.label, this.storageValue);

  final String label;
  final String storageValue;

  static WidgetThemeOption fromStorage(String? value) {
    switch (value) {
      case 'light':
        return WidgetThemeOption.light;
      case 'dark':
        return WidgetThemeOption.dark;
      default:
        return WidgetThemeOption.system;
    }
  }
}

class WidgetConfig {
  const WidgetConfig({
    this.size = WidgetSizeType.standard4x2,
    this.stationId = AppConstants.defaultStationId,
    this.theme = WidgetThemeOption.system,
    this.refreshIntervalMinutes = AppConstants.defaultBackgroundIntervalMinutes,
    this.showExtraParams = true,
  });

  final WidgetSizeType size;
  final String stationId;
  final WidgetThemeOption theme;
  final int refreshIntervalMinutes;
  final bool showExtraParams;

  WidgetConfig copyWith({
    WidgetSizeType? size,
    String? stationId,
    WidgetThemeOption? theme,
    int? refreshIntervalMinutes,
    bool? showExtraParams,
  }) {
    return WidgetConfig(
      size: size ?? this.size,
      stationId: stationId ?? this.stationId,
      theme: theme ?? this.theme,
      refreshIntervalMinutes:
          refreshIntervalMinutes ?? this.refreshIntervalMinutes,
      showExtraParams: showExtraParams ?? this.showExtraParams,
    );
  }

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    return WidgetConfig(
      size: WidgetSizeType.fromStorage(JsonParsers.asString(json['size'])),
      stationId:
          JsonParsers.asString(json['stationId']) ??
          AppConstants.defaultStationId,
      theme: WidgetThemeOption.fromStorage(JsonParsers.asString(json['theme'])),
      refreshIntervalMinutes:
          JsonParsers.asInt(json['refreshIntervalMinutes']) ??
          AppConstants.defaultBackgroundIntervalMinutes,
      showExtraParams: json['showExtraParams'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
    'size': size.storageValue,
    'stationId': stationId,
    'theme': theme.storageValue,
    'refreshIntervalMinutes': refreshIntervalMinutes,
    'showExtraParams': showExtraParams,
  };
}

class InstalledWidgetInstance {
  const InstalledWidgetInstance({
    required this.appWidgetId,
    required this.size,
    required this.stationId,
    required this.theme,
    required this.showExtraParams,
  });

  final int appWidgetId;
  final WidgetSizeType size;
  final String stationId;
  final WidgetThemeOption theme;
  final bool showExtraParams;
}
