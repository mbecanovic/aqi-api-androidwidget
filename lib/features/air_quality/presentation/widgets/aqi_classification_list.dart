import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/aqi_category.dart';

/// Compact reference list of all six official AQI categories,
/// subtly highlighting the currently active category.
class AqiClassificationList extends StatelessWidget {
  const AqiClassificationList({super.key, required this.currentCategory});

  final AqiCategory? currentCategory;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Klasifikacija kvaliteta vazduha (AQI)',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final category in AqiCategory.values)
              _ClassificationRow(
                category: category,
                isCurrent: category == currentCategory,
                brightness: brightness,
              ),
          ],
        ),
      ),
    );
  }
}

class _ClassificationRow extends StatelessWidget {
  const _ClassificationRow({
    required this.category,
    required this.isCurrent,
    required this.brightness,
  });

  final AqiCategory category;
  final bool isCurrent;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final highlightBg = isCurrent
        ? category.badgeBackgroundColor(brightness).withValues(alpha: 0.65)
        : Colors.transparent;
    final labelColor = isCurrent
        ? category.badgeTextColor(brightness)
        : Theme.of(context).colorScheme.onSurface;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlightBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: category.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              category.label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: labelColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            category.rangeLabel,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
              color: isCurrent
                  ? labelColor
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
