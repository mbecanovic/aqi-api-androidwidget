import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_constants.dart';
import '../../stations/data/station_models.dart';
import '../../stations/presentation/stations_controller.dart';
import '../data/widget_config_models.dart';
import 'widget_config_controller.dart';
import 'widget_preview_card.dart';

class WidgetConfigScreen extends ConsumerWidget {
  const WidgetConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final widgetStateAsync = ref.watch(widgetConfigControllerProvider);
    final stationsAsync = ref.watch(stationsControllerProvider);
    final controller = ref.read(widgetConfigControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Početni ekran widget',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () => controller.reloadInstalledWidgets(),
            tooltip: 'Osveži listu aktivnih widgeta',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: widgetStateAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Greška: $e')),
        data: (uiState) {
          final stations =
              stationsAsync.value?.stations ??
              [SavedStation.defaultKragujevac()];
          final selectedStation = stations.firstWhere(
            (s) => s.id == uiState.config.stationId,
            orElse: () => stations.first,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                'Pregled izgleda widgeta',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary
                          .withValues(alpha: 0.14),
                      Theme.of(context).colorScheme.secondary
                          .withValues(alpha: 0.10),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: WidgetPreviewCard(
                  config: uiState.config,
                  station: selectedStation,
                  snapshot: uiState.previewSnapshot,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Podešavanje widgeta',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Veličina',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<WidgetSizeType>(
                        segments: [
                          for (final s in WidgetSizeType.values)
                            ButtonSegment(value: s, label: Text(s.label)),
                        ],
                        selected: {uiState.config.size},
                        onSelectionChanged: (set) =>
                            controller.updateSize(set.first),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Merna stanica',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStation.id,
                        isExpanded: true,
                        items: [
                          for (final s in stations)
                            DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                '${s.displayTitle} (${s.id})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) controller.updateStation(value);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Tema widgeta',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<WidgetThemeOption>(
                        segments: [
                          for (final t in WidgetThemeOption.values)
                            ButtonSegment(value: t, label: Text(t.label)),
                        ],
                        selected: {uiState.config.theme},
                        onSelectionChanged: (set) =>
                            controller.updateTheme(set.first),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Interval osvežavanja u pozadini',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<int>(
                        segments: [
                          for (final mins
                              in AppConstants
                                  .supportedBackgroundIntervalsMinutes)
                            ButtonSegment(
                              value: mins,
                              label: Text('$mins min'),
                            ),
                        ],
                        selected: {uiState.config.refreshIntervalMinutes},
                        onSelectionChanged: (set) =>
                            controller.updateRefreshInterval(set.first),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Android optimizuje tačno vreme pozadinskog osvežavanja radi uštede baterije.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Prikaži PM2.5 i PM10'),
                        subtitle: const Text(
                          'Uključi pojedinačne AQI vrednosti na dnu widgeta',
                        ),
                        value: uiState.config.showExtraParams,
                        onChanged: controller.updateShowExtraParams,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: uiState.isPinning
                    ? null
                    : () => _handlePinWidget(context, controller),
                icon: uiState.isPinning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_to_home_screen_rounded),
                label: const Text(
                  'Dodaj widget na početni ekran',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              if (uiState.installedWidgets.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  'Aktivni widgeti (${uiState.installedWidgets.length})',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final instance in uiState.installedWidgets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _InstalledWidgetCard(
                      instance: instance,
                      stations: stations,
                      onChanged: controller.updateInstalledInstance,
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _handlePinWidget(
    BuildContext context,
    WidgetConfigController controller,
  ) async {
    final supported = await controller.pinConfiguredWidget();
    if (!context.mounted) return;
    if (supported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Zahtev za dodavanje widgeta je poslat sistemu.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ručno dodavanje widgeta'),
        content: const Text(
          'Vaš launcher ne podržava automatsko dodavanje widgeta.\n\n'
          '1. Zadržite prst na praznom delu početnog ekrana.\n'
          '2. Izaberite „Widgeti“ (Widgets).\n'
          '3. Pronađite „Aquarius“ i prevucite 2×2 ili 4×2 widget na ekran.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Razumem'),
          ),
        ],
      ),
    );
  }
}

class _InstalledWidgetCard extends StatelessWidget {
  const _InstalledWidgetCard({
    required this.instance,
    required this.stations,
    required this.onChanged,
  });

  final InstalledWidgetInstance instance;
  final List<SavedStation> stations;
  final ValueChanged<InstalledWidgetInstance> onChanged;

  @override
  Widget build(BuildContext context) {
    final currentStation = stations.firstWhere(
      (s) => s.id == instance.stationId,
      orElse: () => stations.first,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${instance.size.label} • ID #${instance.appWidgetId}',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: currentStation.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Stanica'),
              items: [
                for (final s in stations)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      s.displayTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                onChanged(
                  InstalledWidgetInstance(
                    appWidgetId: instance.appWidgetId,
                    size: instance.size,
                    stationId: value,
                    theme: instance.theme,
                    showExtraParams: instance.showExtraParams,
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<WidgetThemeOption>(
                    initialValue: instance.theme,
                    decoration: const InputDecoration(labelText: 'Tema'),
                    items: [
                      for (final t in WidgetThemeOption.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      onChanged(
                        InstalledWidgetInstance(
                          appWidgetId: instance.appWidgetId,
                          size: instance.size,
                          stationId: instance.stationId,
                          theme: value,
                          showExtraParams: instance.showExtraParams,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                FilterChip(
                  label: const Text('PM2.5/10'),
                  selected: instance.showExtraParams,
                  onSelected: (selected) {
                    onChanged(
                      InstalledWidgetInstance(
                        appWidgetId: instance.appWidgetId,
                        size: instance.size,
                        stationId: instance.stationId,
                        theme: instance.theme,
                        showExtraParams: selected,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
