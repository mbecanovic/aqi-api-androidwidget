import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_constants.dart';
import '../features/air_quality/presentation/air_quality_controller.dart';
import '../features/settings/presentation/onboarding_token_screen.dart';
import '../features/settings/presentation/settings_controller.dart';
import '../features/stations/presentation/stations_controller.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class AquariusApp extends ConsumerStatefulWidget {
  const AquariusApp({super.key});

  @override
  ConsumerState<AquariusApp> createState() => _AquariusAppState();
}

class _AquariusAppState extends ConsumerState<AquariusApp>
    with WidgetsBindingObserver {
  final GlobalKey<AppShellState> _shellKey = GlobalKey<AppShellState>();
  StreamSubscription<String>? _widgetLaunchSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenForWidgetLaunches();
  }

  void _listenForWidgetLaunches() {
    if (kIsWeb || !Platform.isAndroid) return;
    _widgetLaunchSub =
        HomeWidget.launches<String>((uri) {
          if (uri.scheme == 'aquarius' && uri.host == 'open') {
            return uri.queryParameters['stationId'] ?? '';
          }
          return null;
        }).listen((stationId) async {
          if (stationId.isNotEmpty) {
            await ref
                .read(stationsControllerProvider.notifier)
                .selectStation(stationId);
          }
          _shellKey.currentState?.selectTab(0);
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    ref.read(airQualityControllerProvider.notifier).setForegroundActive(active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetLaunchSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsControllerProvider);
    final themeMode = settingsAsync.value?.themeMode ?? ThemeMode.system;

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('sr', 'Latn'), Locale('en')],
      home: settingsAsync.when(
        loading: () => const _MinimalSplashView(),
        error: (_, _) => AppShell(key: _shellKey),
        data: (settings) {
          if (!settings.hasToken && !settings.onboardingDismissed) {
            return const OnboardingTokenScreen();
          }
          return AppShell(key: _shellKey);
        },
      ),
    );
  }
}

class _MinimalSplashView extends StatelessWidget {
  const _MinimalSplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/branding/aquarius_logo_transparent.png',
              width: 104,
              height: 104,
            ),
            const SizedBox(height: 14),
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AquariusColors.lightBackground
                    : AquariusColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
