import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/constants/aqi_category.dart';
import '../../../core/errors/app_exception.dart';
import '../data/station_models.dart';
import 'stations_controller.dart';

class StationsScreen extends ConsumerStatefulWidget {
  const StationsScreen({super.key, required this.onStationSelected});

  final VoidCallback onStationSelected;

  @override
  ConsumerState<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends ConsumerState<StationsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stationsAsync = ref.watch(stationsControllerProvider);
    final controller = ref.read(stationsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Merne stanice',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.tonalIcon(
              onPressed: () => _showAddByIdDialog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Dodaj ID'),
            ),
          ),
        ],
      ),
      body: stationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Greška: $err')),
        data: (state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) => controller.searchWithDebounce(
                  value,
                  AppConstants.searchDebounceDuration,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Pretraži stanice po gradu (npr. Kragujevac, Beograd)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            controller.searchWithDebounce(
                              '',
                              AppConstants.searchDebounceDuration,
                            );
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              if (state.isSearching) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (state.searchError != null) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      state.searchError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              ],
              if (state.searchResults.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Rezultati pretrage',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final result in state.searchResults)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SearchResultTile(
                      result: result,
                      alreadySaved: state.stations.any(
                        (s) => s.id == result.stationId,
                      ),
                      isAdding: state.isAdding,
                      onAdd: () => _addFromSearchResult(result),
                    ),
                  ),
              ],
              const SizedBox(height: 20),
              Text(
                'Sačuvane stanice (${state.stations.length})',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final station in state.stations)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SavedStationCard(
                    station: station,
                    isActive: station.id == state.activeStationId,
                    canDelete: state.stations.length > 1,
                    onTap: () async {
                      await controller.selectStation(station.id);
                      widget.onStationSelected();
                    },
                    onSetDefault: () =>
                        controller.setDefaultStation(station.id),
                    onRename: () => _showRenameDialog(context, station),
                    onDelete: () => _confirmDelete(context, station),
                    onOpenWeb: () => _openStationUrl(station.effectiveUrl),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addFromSearchResult(StationSearchResult result) async {
    try {
      await ref
          .read(stationsControllerProvider.notifier)
          .addStationById(stationId: result.stationId, selectAfterAdd: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stanica ${result.stationId} je dodata.')),
      );
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _showAddByIdDialog(BuildContext context) async {
    final idController = TextEditingController();
    final nameController = TextEditingController();
    String? localError;
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Dodaj stanicu po ID-ju'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: idController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'ID stanice',
                      hintText: 'npr. A377350 ili @14789',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Prilagođeni naziv (opciono)',
                      hintText: 'npr. Centar grada',
                    ),
                  ),
                  if (localError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      localError!,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: submitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Otkaži'),
                ),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final rawId = idController.text.trim();
                          if (rawId.isEmpty) {
                            setDialogState(() {
                              localError = 'Unesite ID merne stanice.';
                            });
                            return;
                          }
                          setDialogState(() {
                            submitting = true;
                            localError = null;
                          });
                          try {
                            await ref
                                .read(stationsControllerProvider.notifier)
                                .addStationById(
                                  stationId: rawId,
                                  customName: nameController.text,
                                  selectAfterAdd: true,
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Stanica $rawId je uspešno proverena i dodata.',
                                  ),
                                ),
                              );
                            }
                          } on AppException catch (e) {
                            setDialogState(() {
                              submitting = false;
                              localError = e.message;
                            });
                          } catch (_) {
                            setDialogState(() {
                              submitting = false;
                              localError = 'Dodavanje stanice nije uspelo.';
                            });
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Proveri i dodaj'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    SavedStation station,
  ) async {
    final nameController = TextEditingController(
      text: station.customName ?? '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prilagođeni naziv stanice'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Naziv (ostavite prazno za originalni)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Otkaži'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(stationsControllerProvider.notifier)
                  .renameStation(station.id, nameController.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Sačuvaj'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SavedStation station,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Brisanje stanice'),
        content: Text(
          'Da li želite da uklonite stanicu „${station.displayTitle}“?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Obriši'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(stationsControllerProvider.notifier)
          .deleteStation(station.id);
    }
  }

  Future<void> _openStationUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    required this.result,
    required this.alreadySaved,
    required this.isAdding,
    required this.onAdd,
  });

  final StationSearchResult result;
  final bool alreadySaved;
  final bool isAdding;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final category = AqiCategory.tryFromAqi(result.aqi);

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:
                category?.badgeBackgroundColor(brightness) ??
                Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            result.aqi != null ? '${result.aqi}' : '—',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color:
                  category?.badgeTextColor(brightness) ??
                  Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        title: Text(
          result.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text('ID: ${result.stationId}'),
        trailing: alreadySaved
            ? const Icon(Icons.check_circle_rounded)
            : FilledButton.tonal(
                onPressed: isAdding ? null : onAdd,
                child: const Text('Dodaj'),
              ),
      ),
    );
  }
}

class _SavedStationCard extends StatelessWidget {
  const _SavedStationCard({
    required this.station,
    required this.isActive,
    required this.canDelete,
    required this.onTap,
    required this.onSetDefault,
    required this.onRename,
    required this.onDelete,
    required this.onOpenWeb,
  });

  final SavedStation station;
  final bool isActive;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onSetDefault;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onOpenWeb;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final category = AqiCategory.tryFromAqi(station.lastAqi);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isActive
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
          width: isActive ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:
                      category?.badgeBackgroundColor(brightness) ??
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      station.lastAqi != null ? '${station.lastAqi}' : '—',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color:
                            category?.badgeTextColor(brightness) ??
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      'AQI',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color:
                            category?.badgeTextColor(brightness) ??
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.displayTitle,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'ID: ${station.id}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        if (isActive)
                          _TagPill(
                            label: 'Aktivna',
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        if (station.isDefault)
                          _TagPill(
                            label: 'Podrazumevana',
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'default':
                      onSetDefault();
                    case 'rename':
                      onRename();
                    case 'web':
                      onOpenWeb();
                    case 'delete':
                      onDelete();
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'default',
                    child: Text('Označi kao podrazumevanu'),
                  ),
                  const PopupMenuItem(
                    value: 'rename',
                    child: Text('Promeni naziv'),
                  ),
                  const PopupMenuItem(
                    value: 'web',
                    child: Text('Otvori na AQICN'),
                  ),
                  if (canDelete)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Obriši stanicu'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
