import 'package:aquarius/core/constants/aqi_category.dart';
import 'package:aquarius/core/utils/aqi_scale_math.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AqiCategory classification boundaries', () {
    test('classifies all required boundary and high AQI values accurately', () {
      expect(AqiCategory.fromAqi(0), AqiCategory.good);
      expect(AqiCategory.fromAqi(50), AqiCategory.good);
      expect(AqiCategory.fromAqi(51), AqiCategory.moderate);
      expect(AqiCategory.fromAqi(100), AqiCategory.moderate);
      expect(AqiCategory.fromAqi(101), AqiCategory.unhealthyForSensitive);
      expect(AqiCategory.fromAqi(150), AqiCategory.unhealthyForSensitive);
      expect(AqiCategory.fromAqi(151), AqiCategory.unhealthy);
      expect(AqiCategory.fromAqi(200), AqiCategory.unhealthy);
      expect(AqiCategory.fromAqi(201), AqiCategory.veryUnhealthy);
      expect(AqiCategory.fromAqi(300), AqiCategory.veryUnhealthy);
      expect(AqiCategory.fromAqi(301), AqiCategory.hazardous);
      expect(AqiCategory.fromAqi(500), AqiCategory.hazardous);
      expect(AqiCategory.fromAqi(650), AqiCategory.hazardous);
      expect(AqiCategory.fromAqi(-10), AqiCategory.good);
    });

    test('uses official hex colors and accessible contrast text colors', () {
      expect(AqiCategory.good.color, const Color(0xFF009966));
      expect(AqiCategory.moderate.color, const Color(0xFFFFDE33));
      expect(AqiCategory.unhealthyForSensitive.color, const Color(0xFFFF9933));
      expect(AqiCategory.unhealthy.color, const Color(0xFFCC0033));
      expect(AqiCategory.veryUnhealthy.color, const Color(0xFF660099));
      expect(AqiCategory.hazardous.color, const Color(0xFF7E0023));

      // Yellow/orange light-mode text must be darkened for contrast
      expect(
        AqiCategory.moderate.readableTextColor(Brightness.light),
        isNot(AqiCategory.moderate.color),
      );
      expect(
        AqiCategory.unhealthyForSensitive.readableTextColor(Brightness.light),
        isNot(AqiCategory.unhealthyForSensitive.color),
      );
      // Dark mode purple/maroon must be brightened for dark surface readability
      expect(
        AqiCategory.hazardous.readableTextColor(Brightness.dark),
        isNot(AqiCategory.hazardous.color),
      );
    });
  });

  group('AqiScaleMath piecewise marker mapping', () {
    const seg = 1.0 / 6.0;

    test('maps boundary values to exact segment edges', () {
      expect(AqiScaleMath.normalizedPosition(0), closeTo(0.0, 1e-6));
      expect(AqiScaleMath.normalizedPosition(50), closeTo(seg, 1e-6));
      expect(AqiScaleMath.normalizedPosition(100), closeTo(2 * seg, 1e-6));
      expect(AqiScaleMath.normalizedPosition(150), closeTo(3 * seg, 1e-6));
      expect(AqiScaleMath.normalizedPosition(200), closeTo(4 * seg, 1e-6));
      expect(AqiScaleMath.normalizedPosition(300), closeTo(5 * seg, 1e-6));
      expect(AqiScaleMath.normalizedPosition(500), closeTo(1.0, 1e-6));
    });

    test(
      'maps intermediate values within their respective category segments',
      () {
        final p51 = AqiScaleMath.normalizedPosition(51);
        expect(p51, greaterThan(seg));
        expect(p51, lessThan(2 * seg));

        final p101 = AqiScaleMath.normalizedPosition(101);
        expect(p101, greaterThan(2 * seg));
        expect(p101, lessThan(3 * seg));

        final p151 = AqiScaleMath.normalizedPosition(151);
        expect(p151, greaterThan(3 * seg));
        expect(p151, lessThan(4 * seg));

        final p201 = AqiScaleMath.normalizedPosition(201);
        expect(p201, greaterThan(4 * seg));
        expect(p201, lessThan(5 * seg));

        // 201-300 spans 100 units, so 250 is midpoint of segment 4
        expect(AqiScaleMath.normalizedPosition(250), closeTo(4.5 * seg, 1e-6));

        final p301 = AqiScaleMath.normalizedPosition(301);
        expect(p301, greaterThan(5 * seg));
        expect(p301, lessThan(1.0));
      },
    );

    test('clamps values above 500 and below 0 safely', () {
      expect(AqiScaleMath.normalizedPosition(501), 1.0);
      expect(AqiScaleMath.normalizedPosition(999), 1.0);
      expect(AqiScaleMath.normalizedPosition(-5), 0.0);
    });
  });
}
