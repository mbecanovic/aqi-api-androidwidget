import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_constants.dart';
import '../../../../core/constants/aqi_category.dart';
import '../../data/air_quality_models.dart';

class AdditionalInfoSection extends StatelessWidget {
  const AdditionalInfoSection({super.key, required this.snapshot});

  final AirQualitySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final hasDominant = snapshot.dominantPollutant != null;
    final hasWeather = snapshot.hasWeatherMetrics;
    final hasForecast = snapshot.forecastDaily.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasDominant || hasWeather) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dodatni parametri',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (hasDominant) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.air_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Dominantni zagađivač: ',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        Text(
                          _formatPollutantName(snapshot.dominantPollutant!),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (hasWeather) const SizedBox(height: 12),
                  ],
                  if (hasWeather)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (snapshot.temperature != null)
                          _MetricChip(
                            icon: Icons.thermostat_rounded,
                            label: 'Temperatura',
                            value:
                                '${snapshot.temperature!.toStringAsFixed(1)} °C',
                          ),
                        if (snapshot.humidity != null)
                          _MetricChip(
                            icon: Icons.water_drop_outlined,
                            label: 'Vlažnost',
                            value: '${snapshot.humidity!.round()} %',
                          ),
                        if (snapshot.pressure != null)
                          _MetricChip(
                            icon: Icons.speed_rounded,
                            label: 'Pritisak',
                            value: '${snapshot.pressure!.round()} hPa',
                          ),
                        if (snapshot.windSpeed != null)
                          _MetricChip(
                            icon: Icons.wind_power_outlined,
                            label: 'Vetar',
                            value:
                                '${snapshot.windSpeed!.toStringAsFixed(1)} m/s',
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (hasForecast) ...[
          _ForecastCard(forecastDaily: snapshot.forecastDaily),
          const SizedBox(height: 12),
        ],
        _AttributionFooter(snapshot: snapshot),
      ],
    );
  }

  String _formatPollutantName(String raw) {
    switch (raw.toLowerCase()) {
      case 'pm25':
        return 'PM2.5';
      case 'pm10':
        return 'PM10';
      case 'o3':
        return 'O₃ (ozon)';
      case 'no2':
        return 'NO₂';
      case 'so2':
        return 'SO₂';
      case 'co':
        return 'CO';
      default:
        return raw.toUpperCase();
    }
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.forecastDaily});

  final Map<String, List<ForecastDay>> forecastDaily;

  @override
  Widget build(BuildContext context) {
    final preferredKey = forecastDaily.containsKey('pm25')
        ? 'pm25'
        : (forecastDaily.containsKey('pm10')
              ? 'pm10'
              : forecastDaily.keys.first);
    final days = forecastDaily[preferredKey] ?? const [];
    if (days.isEmpty) return const SizedBox.shrink();

    final visibleDays = days.take(5).toList();
    final brightness = Theme.of(context).brightness;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Prognoza AQI (${preferredKey.toUpperCase()})',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final day in visibleDays)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        _formatDay(day.day),
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        day.min != null && day.max != null
                            ? 'Min ${day.min} – Max ${day.max}'
                            : 'Prosek',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (day.avg != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AqiCategory.fromAqi(day.avg!)
                              .badgeBackgroundColor(brightness),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${day.avg}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AqiCategory.fromAqi(day.avg!)
                                .badgeTextColor(brightness),
                          ),
                        ),
                      )
                    else
                      const Text('—'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDay(String raw) {
    final parts = raw.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.';
    }
    return raw;
  }
}

class _AttributionFooter extends StatelessWidget {
  const _AttributionFooter({required this.snapshot});

  final AirQualitySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Izvori podataka',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                avatar: const Icon(Icons.public_rounded, size: 16),
                label: const Text('WAQI / AQICN'),
                onPressed: () => _openUrl(snapshot.effectiveStationUrl),
              ),
              for (final attr in snapshot.attributions)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: Text(attr.name),
                  onPressed: attr.url != null
                      ? () => _openUrl(attr.url!)
                      : () => _openUrl(AppConstants.waqiHomeUrl),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
