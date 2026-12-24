import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/aqi_category.dart';
import '../../data/air_quality_models.dart';

/// Prominent PM2.5 and PM10 AQI cards + expandable secondary pollutants section.
class PollutantCardsSection extends StatelessWidget {
  const PollutantCardsSection({super.key, required this.snapshot});

  final AirQualitySnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _PrimaryPollutantCard(
                label: 'PM2.5',
                value: snapshot?.pm25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PrimaryPollutantCard(
                label: 'PM10',
                value: snapshot?.pm10,
              ),
            ),
          ],
        ),
        if (snapshot != null && snapshot!.hasSecondaryPollutants) ...[
          const SizedBox(height: 12),
          _SecondaryPollutantsExpander(snapshot: snapshot!),
        ],
      ],
    );
  }
}

class _PrimaryPollutantCard extends StatelessWidget {
  const _PrimaryPollutantCard({required this.label, required this.value});

  final String label;
  final int? value;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final category = AqiCategory.tryFromAqi(value);
    final valueColor =
        category?.readableTextColor(brightness) ??
        Theme.of(context).colorScheme.onSurfaceVariant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'AQI',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              value != null ? value.toString() : '—',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecondaryPollutantsExpander extends StatelessWidget {
  const _SecondaryPollutantsExpander({required this.snapshot});

  final AirQualitySnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final items = <({String code, String name, double value})>[
      if (snapshot.o3 != null)
        (code: 'O₃', name: 'Ozon (AQI)', value: snapshot.o3!),
      if (snapshot.no2 != null)
        (code: 'NO₂', name: 'Azot-dioksid (AQI)', value: snapshot.no2!),
      if (snapshot.so2 != null)
        (code: 'SO₂', name: 'Sumpor-dioksid (AQI)', value: snapshot.so2!),
      if (snapshot.co != null)
        (code: 'CO', name: 'Ugljen-monoksid (AQI)', value: snapshot.co!),
    ];

    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          title: Text(
            'Ostali zagađivači (${items.length})',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            'Pojedinačni indeksi kvaliteta vazduha',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: items.map((item) {
                final formatted = item.value == item.value.roundToDouble()
                    ? item.value.round().toString()
                    : item.value.toStringAsFixed(1);
                return Container(
                  width: 145,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              'AQI',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatted,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
