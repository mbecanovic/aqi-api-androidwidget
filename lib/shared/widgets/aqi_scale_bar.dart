import 'package:material_ui/material_ui.dart';

import '../../core/constants/aqi_category.dart';
import '../../core/utils/aqi_scale_math.dart';

/// Horizontal 6-segment AQI scale bar with an optional circular marker,
/// shared visually with the native Android Home Screen widget renderer.
class AqiScaleBar extends StatelessWidget {
  const AqiScaleBar({
    super.key,
    this.aqi,
    this.barHeight = 10,
    this.markerSize = 18,
    this.markerRingColor = Colors.white,
    this.markerCenterColor,
  });

  final int? aqi;
  final double barHeight;
  final double markerSize;
  final Color markerRingColor;
  final Color? markerCenterColor;

  @override
  Widget build(BuildContext context) {
    final category = AqiCategory.tryFromAqi(aqi);
    final normalized = aqi != null
        ? AqiScaleMath.normalizedPosition(aqi!)
        : null;
    final ringShadowColor = Colors.black.withValues(alpha: 0.25);

    return SizedBox(
      height: markerSize + 4,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final markerX = normalized != null
              ? (normalized * width).clamp(
                  markerSize / 2,
                  (width - markerSize / 2).clamp(markerSize / 2, width),
                )
              : null;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(barHeight / 2),
                child: SizedBox(
                  height: barHeight,
                  width: width,
                  child: Row(
                    children: [
                      for (final cat in AqiCategory.values)
                        Expanded(child: Container(color: cat.color)),
                    ],
                  ),
                ),
              ),
              if (markerX != null && category != null)
                Positioned(
                  left: markerX - markerSize / 2,
                  child: Container(
                    width: markerSize,
                    height: markerSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: markerRingColor,
                      boxShadow: [
                        BoxShadow(
                          color: ringShadowColor,
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(markerSize * 0.22),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: markerCenterColor ?? category.color,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
