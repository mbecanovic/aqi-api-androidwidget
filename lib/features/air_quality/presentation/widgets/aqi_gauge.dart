import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/aqi_category.dart';
import '../../../../core/utils/aqi_scale_math.dart';

/// Prominent semicircular 6-segment AQI gauge painted with [CustomPainter]
/// matching the reference design, with animated value transitions and
/// piecewise category-aligned marker positioning.
class AqiGauge extends StatelessWidget {
  const AqiGauge({super.key, required this.aqi, this.size = 272});

  final int? aqi;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final category = AqiCategory.tryFromAqi(aqi);
    final targetPosition = aqi != null
        ? AqiScaleMath.normalizedPosition(aqi!)
        : 0.0;
    final targetValue = (aqi ?? 0).toDouble();

    final textColor =
        category?.readableTextColor(brightness) ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    final badgeBg =
        category?.badgeBackgroundColor(brightness) ??
        Theme.of(context).colorScheme.surfaceContainerHighest;
    final badgeText =
        category?.badgeTextColor(brightness) ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    final dividerBg = Theme.of(context).scaffoldBackgroundColor;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: targetPosition),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, animatedPos, _) {
        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetValue),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (context, animatedVal, _) {
            final displayedNumber = aqi != null
                ? animatedVal.round().toString()
                : '—';

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: size,
                  height: size * 0.80,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _AqiGaugePainter(
                            normalizedPosition: aqi != null
                                ? animatedPos
                                : null,
                            activeColor: category?.color,
                            gapColor: dividerBg,
                            brightness: brightness,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'AQI',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayedNumber,
                              style: TextStyle(
                                fontSize: 64,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              constraints: BoxConstraints(
                                maxWidth: size * 0.68,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                category?.label ?? 'Nema podataka',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: badgeText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (category != null) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      category.description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _AqiGaugePainter extends CustomPainter {
  _AqiGaugePainter({
    required this.normalizedPosition,
    required this.activeColor,
    required this.gapColor,
    required this.brightness,
  });

  final double? normalizedPosition;
  final Color? activeColor;
  final Color gapColor;
  final Brightness brightness;

  // 230 degree sweep centered at the top (-90 deg = 270 deg)
  static const double _startAngleDeg = 155.0;
  static const double _totalSweepDeg = 230.0;
  static const double _gapDeg = 2.2;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.088;
    final radius = (size.width / 2) - strokeWidth;
    final center = Offset(size.width / 2, size.width * 0.49);
    final rect = Rect.fromCircle(center: center, radius: radius);

    const categories = AqiCategory.values;
    final segmentSweepDeg =
        (_totalSweepDeg - _gapDeg * (categories.length - 1)) /
        categories.length;

    for (var i = 0; i < categories.length; i++) {
      final segStartDeg = _startAngleDeg + i * (segmentSweepDeg + _gapDeg);
      final paint = Paint()
        ..color = categories[i].color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = (i == 0 || i == categories.length - 1)
            ? StrokeCap.round
            : StrokeCap.butt;

      canvas.drawArc(
        rect,
        _degToRad(segStartDeg),
        _degToRad(segmentSweepDeg),
        false,
        paint,
      );

      // Re-paint clean inner bevel/cut on inner ends of outer rounded segments
      if (i == 0) {
        final innerEndDeg = segStartDeg + segmentSweepDeg;
        final cutPaint = Paint()
          ..color = categories[i].color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(
          rect,
          _degToRad(innerEndDeg - 6),
          _degToRad(6),
          false,
          cutPaint,
        );
      } else if (i == categories.length - 1) {
        final cutPaint = Paint()
          ..color = categories[i].color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt;
        canvas.drawArc(
          rect,
          _degToRad(segStartDeg),
          _degToRad(6),
          false,
          cutPaint,
        );
      }
    }

    // Draw circular marker & subtle inner tick when AQI is available
    if (normalizedPosition != null) {
      final markerAngleRad = _degToRad(
        _startAngleDeg + normalizedPosition! * _totalSweepDeg,
      );

      final markerCenter = Offset(
        center.dx + radius * math.cos(markerAngleRad),
        center.dy + radius * math.sin(markerAngleRad),
      );

      // Subtle inner needle tick pointing inward from the arc
      final tickStart = Offset(
        center.dx + (radius - strokeWidth * 0.55) * math.cos(markerAngleRad),
        center.dy + (radius - strokeWidth * 0.55) * math.sin(markerAngleRad),
      );
      final tickEnd = Offset(
        center.dx + (radius - strokeWidth * 1.15) * math.cos(markerAngleRad),
        center.dy + (radius - strokeWidth * 1.15) * math.sin(markerAngleRad),
      );
      final tickPaint = Paint()
        ..color = brightness == Brightness.dark
            ? Colors.white70
            : const Color(0xFF475569)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(tickStart, tickEnd, tickPaint);

      final outerRadius = strokeWidth * 0.62;
      final shadowPath = Path()
        ..addOval(Rect.fromCircle(center: markerCenter, radius: outerRadius));
      canvas.drawShadow(
        shadowPath,
        Colors.black.withValues(alpha: 0.45),
        4,
        true,
      );

      canvas.drawCircle(
        markerCenter,
        outerRadius,
        Paint()..color = Colors.white,
      );

      canvas.drawCircle(
        markerCenter,
        outerRadius * 0.48,
        Paint()..color = activeColor ?? const Color(0xFF18212B),
      );
    }
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;

  @override
  bool shouldRepaint(covariant _AqiGaugePainter oldDelegate) {
    return oldDelegate.normalizedPosition != normalizedPosition ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.gapColor != gapColor ||
        oldDelegate.brightness != brightness;
  }
}
