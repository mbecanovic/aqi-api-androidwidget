import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/home_widget/services/background_refresh_service.dart';
import 'features/settings/data/settings_models.dart';
import 'core/storage/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const backgroundService = BackgroundRefreshService();
  await backgroundService.initialize();

  // Ensure periodic background sync is registered with current saved interval
  final settingsRepo = SettingsRepository(storage: SharedPrefsAsyncStorage());
  final intervalMinutes = await settingsRepo.loadRefreshIntervalMinutes();
  await backgroundService.schedulePeriodicRefresh(intervalMinutes);

  runApp(const ProviderScope(child: AquariusApp()));
}
