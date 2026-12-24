import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../air_quality/data/air_quality_models.dart';
import '../../stations/data/station_models.dart';
import '../data/widget_config_models.dart';

/// Synchronizes token-free air quality snapshots and station metadata with
/// Android's `HomeWidgetPreferences` shared storage used by native widgets.
class HomeWidgetSyncService {
  const HomeWidgetSyncService();

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<void> pushStationSnapshot({
    required SavedStation station,
    required AirQualitySnapshot? snapshot,
    required bool isOffline,
  }) async {
    if (!_isAndroid) return;

    final measurementTime = snapshot?.measurementTimeUtc;
    final payload = <String, dynamic>{
      'stationId': station.id,
      'city': station.shortCity,
      'locationName': station.subtitleLocation,
      'displayTitle': station.displayTitle,
      'aqi': snapshot?.aqi ?? station.lastAqi,
      'pm25': snapshot?.pm25,
      'pm10': snapshot?.pm10,
      'measurementTimeMs': measurementTime?.millisecondsSinceEpoch,
      'measurementTimeLabel': DateTimeUtils.formatHourMinute(measurementTime),
      'fetchedAtMs':
          snapshot?.fetchedAtUtc.millisecondsSinceEpoch ??
          DateTime.now().toUtc().millisecondsSinceEpoch,
      'isOffline': isOffline,
    };

    await HomeWidget.saveWidgetData<String>(
      'station_${station.id}_json',
      jsonEncode(payload),
    );
    await refreshAndroidWidgets();
  }

  Future<void> syncStationsSummary(List<SavedStation> stations) async {
    if (!_isAndroid) return;

    final summary = stations
        .map(
          (s) => {
            'id': s.id,
            'city': s.shortCity,
            'locationName': s.subtitleLocation,
            'displayTitle': s.displayTitle,
          },
        )
        .toList();

    final defaultStation = stations.firstWhere(
      (s) => s.isDefault,
      orElse: () => stations.first,
    );

    await HomeWidget.saveWidgetData<String>(
      'saved_stations_summary_json',
      jsonEncode(summary),
    );
    await HomeWidget.saveWidgetData<String>(
      'default_station_id',
      defaultStation.id,
    );
  }

  Future<void> refreshAndroidWidgets() async {
    if (!_isAndroid) return;
    await Future.wait([
      HomeWidget.updateWidget(
        qualifiedAndroidName: AppConstants.widget4x2QualifiedName,
      ),
      HomeWidget.updateWidget(
        qualifiedAndroidName: AppConstants.widget2x2QualifiedName,
      ),
    ]);
  }

  /// Requests Android to pin either the 4×2 or 2×2 widget configured in [config].
  /// Returns `true` if pinning prompt was launched, or `false` if launcher
  /// does not support programmatic widget pinning.
  Future<bool> requestPinWidget(WidgetConfig config) async {
    if (!_isAndroid) return false;

    final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
    if (!supported) return false;

    await HomeWidget.saveWidgetData<String>(
      'pending_widget_station_id',
      config.stationId,
    );
    await HomeWidget.saveWidgetData<String>(
      'pending_widget_theme',
      config.theme.storageValue,
    );
    await HomeWidget.saveWidgetData<bool>(
      'pending_widget_show_extra',
      config.showExtraParams,
    );
    await HomeWidget.saveWidgetData<int>(
      'pending_widget_timestamp_ms',
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );

    final qualifiedName = config.size == WidgetSizeType.compact2x2
        ? AppConstants.widget2x2QualifiedName
        : AppConstants.widget4x2QualifiedName;

    await HomeWidget.requestPinWidget(qualifiedAndroidName: qualifiedName);
    return true;
  }

  /// Returns all currently pinned Android widget instances with their
  /// individual configuration.
  Future<List<InstalledWidgetInstance>> getInstalledWidgets() async {
    if (!_isAndroid) return const [];
    try {
      final rawList = await HomeWidget.getInstalledWidgets();
      final result = <InstalledWidgetInstance>[];
      for (final info in rawList) {
        final widgetId = info.androidWidgetId;
        if (widgetId == null) continue;

        final isCompact = (info.androidClassName ?? '').contains(
          'CompactWidget',
        );
        final size = isCompact
            ? WidgetSizeType.compact2x2
            : WidgetSizeType.standard4x2;

        final stationId =
            await HomeWidget.getWidgetData<String>(
              'widget_${widgetId}_station_id',
            ) ??
            await HomeWidget.getWidgetData<String>('default_station_id') ??
            AppConstants.defaultStationId;

        final themeRaw = await HomeWidget.getWidgetData<String>(
          'widget_${widgetId}_theme',
        );
        final showExtra =
            await HomeWidget.getWidgetData<bool>(
              'widget_${widgetId}_show_extra',
            ) ??
            true;

        result.add(
          InstalledWidgetInstance(
            appWidgetId: widgetId,
            size: size,
            stationId: stationId,
            theme: WidgetThemeOption.fromStorage(themeRaw),
            showExtraParams: showExtra,
          ),
        );
      }
      return result;
    } catch (_) {
      return const [];
    }
  }

  Future<void> updateInstalledWidgetConfig(
    InstalledWidgetInstance instance,
  ) async {
    if (!_isAndroid) return;

    await HomeWidget.saveWidgetData<String>(
      'widget_${instance.appWidgetId}_station_id',
      instance.stationId,
    );
    await HomeWidget.saveWidgetData<String>(
      'widget_${instance.appWidgetId}_theme',
      instance.theme.storageValue,
    );
    await HomeWidget.saveWidgetData<bool>(
      'widget_${instance.appWidgetId}_show_extra',
      instance.showExtraParams,
    );
    await refreshAndroidWidgets();
  }
}
