import 'package:material_ui/material_ui.dart';

import '../features/air_quality/presentation/overview_screen.dart';
import '../features/home_widget/presentation/widget_config_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/stations/presentation/stations_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTabIndex = 0});

  final int initialTabIndex;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late int _selectedIndex = widget.initialTabIndex;

  void selectTab(int index) {
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
  }

  void _openSettings() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          OverviewScreen(
            onOpenSettings: _openSettings,
            onOpenStations: () => selectTab(1),
          ),
          StationsScreen(onStationSelected: () => selectTab(0)),
          const WidgetConfigScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: selectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Pregled',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon: Icon(Icons.location_on_rounded),
            label: 'Stanice',
          ),
          NavigationDestination(
            icon: Icon(Icons.widgets_outlined),
            selectedIcon: Icon(Icons.widgets_rounded),
            label: 'Widget',
          ),
        ],
      ),
    );
  }
}
