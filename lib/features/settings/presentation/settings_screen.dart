import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../air_quality/presentation/air_quality_controller.dart';
import '../../stations/presentation/stations_controller.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _tokenController = TextEditingController();
  bool _obscureToken = true;
  bool _isBusy = false;
  bool _tokenLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadExistingToken();
  }

  Future<void> _loadExistingToken() async {
    final token = await ref
        .read(settingsControllerProvider.notifier)
        .readToken();
    if (!mounted) return;
    setState(() {
      _tokenController.text = token ?? '';
      _tokenLoaded = true;
    });
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsControllerProvider);
    final stationsAsync = ref.watch(stationsControllerProvider);
    final settingsController = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Podešavanja',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Greška: $e')),
        data: (settings) {
          final stations = stationsAsync.value?.stations ?? const [];
          final defaultStation = stationsAsync.value?.defaultStation;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'WAQI API token',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Token se čuva isključivo u šifrovanom skladištu uređaja i ne deli se u logovima niti u widget podacima.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tokenController,
                        obscureText: _obscureToken,
                        enabled: _tokenLoaded && !_isBusy,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'API token',
                          hintText: 'Unesite lični WAQI API token',
                          suffixIcon: IconButton(
                            tooltip: _obscureToken
                                ? 'Prikaži token'
                                : 'Sakrij token',
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureToken = !_obscureToken;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: _isBusy ? null : _saveAndValidateToken,
                            child: _isBusy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Sačuvaj i proveri'),
                          ),
                          OutlinedButton(
                            onPressed: _isBusy ? null : _validateOnly,
                            child: const Text('Proveri validnost'),
                          ),
                          if (settings.hasToken)
                            TextButton(
                              onPressed: _isBusy ? null : _clearToken,
                              child: const Text('Ukloni token'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (stations.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Podrazumevana merna stanica',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: defaultStation?.id,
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
                            if (value != null) {
                              ref
                                  .read(stationsControllerProvider.notifier)
                                  .setDefaultStation(value);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Izgled aplikacije',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Svetla'),
                            icon: Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Tamna'),
                            icon: Icon(Icons.dark_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('Sistem'),
                            icon: Icon(Icons.brightness_auto_outlined),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (set) =>
                            settingsController.setThemeMode(set.first),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Interval pozadinskog osvežavanja',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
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
                        selected: {settings.refreshIntervalMinutes},
                        onSelectionChanged: (set) =>
                            settingsController.setRefreshInterval(set.first),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pozadinsko osvežavanje koristi Android WorkManager (najmanji interval 15 min). Sistem može prilagoditi tačno vreme u zavisnosti od Doze režima i baterije.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text(AppConstants.appName),
                      subtitle: const Text(
                        '${AppConstants.appDescription} • Verzija ${AppConstants.appVersion}',
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.menu_book_outlined),
                      title: const Text('WAQI JSON API dokumentacija'),
                      subtitle: const Text('aqicn.org/json-api/doc/'),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openUrl(AppConstants.waqiJsonDocsUrl),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.public_rounded),
                      title: const Text('World Air Quality Index (AQICN)'),
                      subtitle: const Text(
                        'Podaci i izvori merenja pripadaju WAQI projektu i lokalnim agencijama.',
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openUrl(AppConstants.waqiHomeUrl),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.restart_alt_rounded,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        'Resetuj lokalna podešavanja',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Briše sačuvane stanice, temu i API token',
                      ),
                      onTap: () => _confirmReset(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveAndValidateToken() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      _showSnack('Unesite WAQI API token.');
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref
          .read(settingsControllerProvider.notifier)
          .saveToken(token, validate: true);
      await ref
          .read(airQualityControllerProvider.notifier)
          .refresh(force: true);
      if (!mounted) return;
      _showSnack('Token je validan i bezbedno sačuvan.');
    } on AppException catch (e) {
      if (!mounted) return;
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _validateOnly() async {
    setState(() => _isBusy = true);
    try {
      await ref
          .read(settingsControllerProvider.notifier)
          .validateSavedOrInputToken(_tokenController.text);
      if (!mounted) return;
      _showSnack('WAQI API token je validan.');
    } on AppException catch (e) {
      if (!mounted) return;
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _clearToken() async {
    await ref.read(settingsControllerProvider.notifier).clearToken();
    if (!mounted) return;
    _tokenController.clear();
    _showSnack('API token je uklonjen sa uređaja.');
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resetovanje podešavanja'),
        content: const Text(
          'Ova radnja će obrisati API token, sve dodate stanice i lokalne postavke. Nastaviti?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Otkaži'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resetuj'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(settingsControllerProvider.notifier).resetAllSettings();
    await ref.read(stationsControllerProvider.notifier).reloadAfterReset();
    if (!mounted) return;
    _tokenController.clear();
    _showSnack('Lokalna podešavanja su resetovana.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
