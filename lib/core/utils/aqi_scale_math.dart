import '../constants/aqi_category.dart';

/// Utilities for mapping AQI values onto the 6-segment gauge / linear bar
/// according to official AQI category breakpoints rather than a naive linear scale.
class AqiScaleMath {
  AqiScaleMath._();

  static const int segmentCount = 6;
  static const double segmentWidth = 1.0 / segmentCount;

  /// Maps an AQI value onto a normalized position in `[0.0, 1.0]` across
  /// the 6 equal-width visual segments:
  /// - `[0..50]`   -> `[0/6, 1/6]`
  /// - `[50..100]` -> `[1/6, 2/6]`
  /// - `[100..150]` -> `[2/6, 3/6]`
  /// - `[150..200]` -> `[3/6, 4/6]`
  /// - `[200..300]` -> `[4/6, 5/6]`
  /// - `[300..500+]` -> `[5/6, 6/6]` (values > 500 clamp at 1.0)
  static double normalizedPosition(num aqi) {
    final value = aqi.toDouble();
    if (value.isNaN || value <= 0) return 0.0;

    if (value <= 50) {
      return (value / 50.0) * segmentWidth;
    }
    if (value <= 100) {
      return segmentWidth + ((value - 50.0) / 50.0) * segmentWidth;
    }
    if (value <= 150) {
      return 2 * segmentWidth + ((value - 100.0) / 50.0) * segmentWidth;
    }
    if (value <= 200) {
      return 3 * segmentWidth + ((value - 150.0) / 50.0) * segmentWidth;
    }
    if (value <= 300) {
      return 4 * segmentWidth + ((value - 200.0) / 100.0) * segmentWidth;
    }

    if (value >= 500) return 1.0;

    final hazardousFraction = ((value - 300.0) / 200.0).clamp(0.0, 1.0);
    return (5 * segmentWidth + hazardousFraction * segmentWidth).clamp(
      0.0,
      1.0,
    );
  }

  /// Returns the segment index `[0..5]` corresponding to [aqi].
  static int segmentIndex(int aqi) => AqiCategory.fromAqi(aqi).index;
}
