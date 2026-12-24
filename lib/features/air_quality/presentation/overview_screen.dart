import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/aqi_category.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/aquarius_header_logo.dart';
import '../domain/air_quality_state.dart';
import 'air_quality_controller.dart';
import 'widgets/additional_info_section.dart';
import 'widgets/aqi_classification_list.dart';
import 'widgets/aqi_gauge.dart';
import 'widgets/overview_skeleton.dart';
import 'widgets/pollutant_cards.dart';

class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenStations,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenStations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(airQualityControllerProvider);
    final controller = ref.read(airQualityControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => controller.refresh(force: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _TopHeaderBar(
                      isRefreshing: state.isRefreshing,
                      onOpenSettings: onOpenSettings,
                      onManualRefresh: () => controller.refresh(force: true),
                    ),
                    const SizedBox(height: 16),
                    _StationHeader(state: state, onTapStation: onOpenStations),
                    const SizedBox(height: 16),
                    ..._buildStatusBanners(context, state, controller),
                    if (state.isLoading && state.snapshot == null)
                      const OverviewSkeleton()
                    else if (state.snapshot == null)
                      _EmptyOrErrorCard(
                        state: state,
                        onRetry: () => controller.refresh(force: true),
                        onOpenSettings: onOpenSettings,
                      )
                    else ...[
                      Center(child: AqiGauge(aqi: state.snapshot!.aqi)),
                      const SizedBox(height: 20),
                      PollutantCardsSection(snapshot: state.snapshot),
                      const SizedBox(height: 16),
                      AqiClassificationList(
                        currentCategory: AqiCategory.tryFromAqi(
                          state.snapshot!.aqi,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AdditionalInfoSection(snapshot: state.snapshot!),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStatusBanners(
    BuildContext context,
    AirQualityState state,
    AirQualityController controller,
  ) {
    final banners = <Widget>[];
    final snapshot = state.snapshot;
    if (snapshot == null) return banners;

    if (state.isOffline) {
      banners.add(
        _StatusBanner(
          icon: Icons.wifi_off_rounded,
          text: 'Nema internet konekcije. Prikazuju se poslednji sačuvani podaci.',
          color: const Color(0xFFB45309),
          actionLabel: 'Osveži',
          onAction: () => controller.refresh(force: true),
        ),
      );
      banners.add(const SizedBox(height: 10));
    } else if (state.error != null) {
      banners.add(
        _StatusBanner(
          icon: Icons.error_outline_rounded,
          text: state.error!.message,
          color: Theme.of(context).colorScheme.error,
          actionLabel:
              state.error!.type == AppErrorType.invalidToken ||
                  state.error!.type == AppErrorType.missingToken
              ? 'Podešavanja'
              : 'Osveži',
          onAction:
              state.error!.type == AppErrorType.invalidToken ||
                  state.error!.type == AppErrorType.missingToken
              ? onOpenSettings
              : () => controller.refresh(force: true),
        ),
      );
      banners.add(const SizedBox(height: 10));
    }

    if (state.isStale) {
      banners.add(
        _StatusBanner(
          icon: Icons.schedule_rounded,
          text: 'Merenje je starije od 2 sata (potencijalno zastareli podaci).',
          color: Theme.of(context).colorScheme.secondary,
        ),
      );
      banners.add(const SizedBox(height: 10));
    }

    return banners;
  }
}

class _TopHeaderBar extends StatelessWidget {
  const _TopHeaderBar({
    required this.isRefreshing,
    required this.onOpenSettings,
    required this.onManualRefresh,
  });

  final bool isRefreshing;
  final VoidCallback onOpenSettings;
  final VoidCallback onManualRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AquariusHeaderLogo(),
        const Spacer(),
        if (isRefreshing)
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          )
        else
          IconButton(
            onPressed: onManualRefresh,
            tooltip: 'Osveži podatke',
            icon: const Icon(Icons.refresh_rounded),
          ),
        IconButton(
          onPressed: onOpenSettings,
          tooltip: 'Podešavanja',
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    );
  }
}

class _StationHeader extends StatelessWidget {
  const _StationHeader({required this.state, required this.onTapStation});

  final AirQualityState state;
  final VoidCallback onTapStation;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final measurementTime = snapshot?.measurementTimeUtc;
    final fetchedTime = snapshot?.fetchedAtUtc;

    return InkWell(
      onTap: onTapStation,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_rounded,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    state.activeStation.displayTitle,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Icon(
                  Icons.swap_horiz_rounded,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  Text(
                    measurementTime != null
                        ? 'Merenje stanice: ${DateTimeUtils.formatShortTime(measurementTime)}'
                        : 'Vreme merenja: —',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (fetchedTime != null)
                    Text(
                      'Preuzeto: ${DateTimeUtils.formatShortTime(fetchedTime)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.icon,
    required this.text,
    required this.color,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final Color color;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class _EmptyOrErrorCard extends StatelessWidget {
  const _EmptyOrErrorCard({
    required this.state,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final AirQualityState state;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final error = state.error;
    final needsToken =
        error?.type == AppErrorType.missingToken ||
        error?.type == AppErrorType.invalidToken;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              state.isOffline
                  ? Icons.wifi_off_rounded
                  : (needsToken ? Icons.key_rounded : Icons.cloud_off_rounded),
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              needsToken
                  ? 'Potreban je WAQI API token'
                  : (state.isOffline
                        ? 'Nema internet konekcije'
                        : 'Podaci trenutno nisu dostupni'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              error?.message ??
                  'Aplikacija još nije preuzela merenja za ovu stanicu.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (needsToken)
                  FilledButton.icon(
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Unesi API token'),
                  ),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Pokušaj ponovo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
