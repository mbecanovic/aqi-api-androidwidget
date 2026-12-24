import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../../../core/utils/json_parsers.dart';
import '../../../shared/services/app_providers.dart';
import '../../air_quality/data/air_quality_models.dart';
import '../../settings/presentation/settings_controller.dart';
import '../../stations/presentation/stations_controller.dart';
import '../data/widget_config_models.dart';

class WidgetConfigUiState {
  const WidgetConfigUiState({
    required this.config,
    this.previewSnapshot,
    this.installedWidgets = const [],
    this.isPinning = false,
    this.isLoadingPreview = false,
  });

  final WidgetConfig config;
  final AirQualitySnapshot? previewSnapshot;
  final List<InstalledWidgetInstance> installedWidgets;
  final bool isPinning;
  final bool isLoadingPreview;

  WidgetConfigUiState copyWith({
    WidgetConfig? config,
    AirQualitySnapshot? previewSnapshot,
    bool clearPreviewSnapshot = false,
    List<InstalledWidgetInstance>? installedWidgets,
    bool? isPinning,
    bool? isLoadingPreview,
  }) {
    return WidgetConfigUiState(
      config: config ?? this.config,
      previewSnapshot: clearPreviewSnapshot
          ? null
          : (previewSnapshot ?? this.previewSnapshot),
      installedWidgets: installedWidgets ?? this.installedWidgets,
      isPinning: isPinning ?? this.isPinning,
      isLoadingPreview: isLoadingPreview ?? this.isLoadingPreview,
    );
  }
}

class WidgetConfigController extends AsyncNotifier<WidgetConfigUiState> {
  @override
  Future<WidgetConfigUiState> build() async {
    final storage = ref.read(keyValueStorageProvider);
    final rawDraft = await storage.getString(StorageKeys.widgetConfigDraft);

    final stationsState = ref.watch(stationsControllerProvider).value;
    final settingsState = ref.watch(settingsControllerProvider).value;

    WidgetConfig config = const WidgetConfig();
    if (rawDraft != null && rawDraft.isNotEmpty) {
      try {
        final decoded = JsonParsers.asMap(jsonDecode(rawDraft));
        if (decoded != null) {
          config = WidgetConfig.fromJson(decoded);
        }
      } catch (_) {}
    } else if (stationsState != null) {
      config = config.copyWith(stationId: stationsState.activeStationId);
    }

    if (stationsState != null &&
        !stationsState.stations.any((s) => s.id == config.stationId)) {
      config = config.copyWith(stationId: stationsState.activeStationId);
    }

    if (settingsState != null) {
      config = config.copyWith(
        refreshIntervalMinutes: settingsState.refreshIntervalMinutes,
      );
    }

    final snapshot = await ref
        .read(airQualityRepositoryProvider)
        .loadCachedSnapshot(config.stationId);
    final installed = await ref
        .read(homeWidgetSyncServiceProvider)
        .getInstalledWidgets();

    return WidgetConfigUiState(
      config: config,
      previewSnapshot: snapshot,
      installedWidgets: installed,
    );
  }

  Future<void> updateSize(WidgetSizeType size) async {
    await _saveDraft((c) => c.copyWith(size: size));
  }

  Future<void> updateTheme(WidgetThemeOption theme) async {
    await _saveDraft((c) => c.copyWith(theme: theme));
  }

  Future<void> updateShowExtraParams(bool show) async {
    await _saveDraft((c) => c.copyWith(showExtraParams: show));
  }

  Future<void> updateRefreshInterval(int minutes) async {
    await ref
        .read(settingsControllerProvider.notifier)
        .setRefreshInterval(minutes);
    await _saveDraft((c) => c.copyWith(refreshIntervalMinutes: minutes));
  }

  Future<void> updateStation(String stationId) async {
    await _saveDraft((c) => c.copyWith(stationId: stationId));
    await _refreshPreviewSnapshot(stationId);
  }

  Future<void> reloadInstalledWidgets() async {
    final current = state.value;
    if (current == null) return;
    final installed = await ref
        .read(homeWidgetSyncServiceProvider)
        .getInstalledWidgets();
    if (!ref.mounted) return;
    state = AsyncData(current.copyWith(installedWidgets: installed));
  }

  Future<void> updateInstalledInstance(InstalledWidgetInstance instance) async {
    await ref
        .read(homeWidgetSyncServiceProvider)
        .updateInstalledWidgetConfig(instance);
    await reloadInstalledWidgets();
  }

  /// Requests Android to pin the configured widget. Returns `true` when
  /// the launcher supports automatic pinning, `false` when manual instructions
  /// should be shown.
  Future<bool> pinConfiguredWidget() async {
    final current = state.value;
    if (current == null) return false;
    state = AsyncData(current.copyWith(isPinning: true));

    try {
      final stations = ref.read(stationsControllerProvider).value?.stations;
      if (stations != null) {
        await ref
            .read(homeWidgetSyncServiceProvider)
            .syncStationsSummary(stations);
        final targetStation = stations.firstWhere(
          (s) => s.id == current.config.stationId,
          orElse: () => stations.first,
        );
        final snapshot = await ref
            .read(airQualityRepositoryProvider)
            .loadCachedSnapshot(targetStation.id);
        await ref
            .read(homeWidgetSyncServiceProvider)
            .pushStationSnapshot(
              station: targetStation,
              snapshot: snapshot,
              isOffline: false,
            );
      }

      final launched = await ref
          .read(homeWidgetSyncServiceProvider)
          .requestPinWidget(current.config);
      await reloadInstalledWidgets();
      return launched;
    } finally {
      if (ref.mounted) {
        final latest = state.value;
        if (latest != null) {
          state = AsyncData(latest.copyWith(isPinning: false));
        }
      }
    }
  }

  Future<void> _saveDraft(WidgetConfig Function(WidgetConfig) transform) async {
    final current = state.value;
    if (current == null) return;
    final updated = transform(current.config);
    state = AsyncData(current.copyWith(config: updated));
    await ref
        .read(keyValueStorageProvider)
        .setString(StorageKeys.widgetConfigDraft, jsonEncode(updated.toJson()));
  }

  Future<void> _refreshPreviewSnapshot(String stationId) async {
    final current = state.value;
    if (current == null) return;

    final repo = ref.read(airQualityRepositoryProvider);
    final cached = await repo.loadCachedSnapshot(stationId);
    if (!ref.mounted) return;
    state = AsyncData(
      current.copyWith(
        previewSnapshot: cached,
        clearPreviewSnapshot: cached == null,
        isLoadingPreview: cached == null,
      ),
    );

    if (cached == null) {
      final fetched = await repo.fetchStation(
        stationId: stationId,
        force: false,
      );
      if (!ref.mounted) return;
      final latest = state.value;
      if (latest != null) {
        state = AsyncData(
          latest.copyWith(
            previewSnapshot: fetched.snapshot,
            isLoadingPreview: false,
          ),
        );
      }
    }
  }
}

final widgetConfigControllerProvider =
    AsyncNotifierProvider<WidgetConfigController, WidgetConfigUiState>(
      WidgetConfigController.new,
    );
