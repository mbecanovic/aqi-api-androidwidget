import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/aqi_category.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/aqi_scale_bar.dart';
import '../../air_quality/data/air_quality_models.dart';
import '../../stations/data/station_models.dart';
import '../data/widget_config_models.dart';

/// Live visual preview of the Android Home Screen widgets (4×2 and 2×2),
/// sharing the exact same AQI colors, scale math, and typography as native Kotlin.
class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.config,
    required this.station,
    this.snapshot,
  });

  final WidgetConfig config;
  final SavedStation station;
  final AirQualitySnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final platformDark = Theme.of(context).brightness == Brightness.dark;
    final isDark = switch (config.theme) {
      WidgetThemeOption.light => false,
      WidgetThemeOption.dark => true,
      WidgetThemeOption.system => platformDark,
    };

    final brightness = isDark ? Brightness.dark : Brightness.light;
    final bgColor = isDark
        ? AquariusColors.darkSurface
        : AquariusColors.lightBackground;
    final borderColor = isDark
        ? AquariusColors.darkBorder
        : AquariusColors.lightBorder;
    final primaryText = isDark
        ? AquariusColors.primaryTextDark
        : AquariusColors.primaryTextLight;
    final secondaryText = isDark
        ? AquariusColors.secondaryTextDark
        : AquariusColors.secondaryTextLight;

    final aqi = snapshot?.aqi ?? station.lastAqi;
    final pm25 = snapshot?.pm25;
    final pm10 = snapshot?.pm10;
    final category = AqiCategory.tryFromAqi(aqi);
    final timeLabel = DateTimeUtils.formatHourMinute(
      snapshot?.measurementTimeUtc ?? station.lastUpdatedUtc,
    );

    final aqiTextColor =
        category?.readableTextColor(brightness) ?? secondaryText;
    final badgeBg =
        category?.badgeBackgroundColor(brightness) ??
        (isDark ? AquariusColors.darkSurfaceVariant : const Color(0xFFECE5DA));
    final badgeText = category?.badgeTextColor(brightness) ?? secondaryText;

    if (config.size == WidgetSizeType.compact2x2) {
      return Center(
        child: Container(
          width: 215,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on_rounded, size: 15, color: primaryText),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      station.shortCity,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: primaryText,
                      ),
                    ),
                  ),
                  Icon(Icons.refresh_rounded, size: 14, color: secondaryText),
                  const SizedBox(width: 3),
                  Text(
                    timeLabel,
                    style: TextStyle(fontSize: 11, color: secondaryText),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    aqi != null ? '$aqi' : '—',
                    style: TextStyle(
                      fontSize: 40,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      color: aqiTextColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'AQI',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  category?.label ?? 'Nema podataka',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeText,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AqiScaleBar(
                aqi: aqi,
                barHeight: 7,
                markerSize: 13,
                markerRingColor: Colors.white,
                markerCenterColor: category?.color,
              ),
              if (config.showExtraParams) ...[
                const SizedBox(height: 8),
                Divider(height: 1, color: borderColor),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CompactPollutantText(
                      label: 'PM2.5',
                      value: pm25,
                      brightness: brightness,
                      secondaryText: secondaryText,
                    ),
                    _CompactPollutantText(
                      label: 'PM10',
                      value: pm10,
                      brightness: brightness,
                      secondaryText: secondaryText,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    // 4x2 Standard Widget Preview
    return Center(
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_rounded, size: 18, color: primaryText),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        station.shortCity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: primaryText,
                        ),
                      ),
                      Text(
                        station.subtitleLocation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: secondaryText),
                      ),
                    ],
                  ),
                ),
                Image.asset(
                  'assets/branding/aquarius_logo_transparent.png',
                  width: 18,
                  height: 18,
                ),
                const SizedBox(width: 8),
                Icon(Icons.refresh_rounded, size: 18, color: secondaryText),
                const SizedBox(width: 4),
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  aqi != null ? '$aqi' : '—',
                  style: TextStyle(
                    fontSize: 44,
                    height: 1.0,
                    fontWeight: FontWeight.w800,
                    color: aqiTextColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'AQI',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      category?.label ?? 'Nema podataka',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: badgeText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AqiScaleBar(
              aqi: aqi,
              barHeight: 9,
              markerSize: 16,
              markerRingColor: Colors.white,
              markerCenterColor: category?.color,
            ),
            if (config.showExtraParams) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: borderColor),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StandardPollutantRow(
                      label: 'PM2.5',
                      value: pm25,
                      brightness: brightness,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                    ),
                  ),
                  Container(width: 1, height: 22, color: borderColor),
                  Expanded(
                    child: _StandardPollutantRow(
                      label: 'PM10',
                      value: pm10,
                      brightness: brightness,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StandardPollutantRow extends StatelessWidget {
  const _StandardPollutantRow({
    required this.label,
    required this.value,
    required this.brightness,
    required this.primaryText,
    required this.secondaryText,
  });

  final String label;
  final int? value;
  final Brightness brightness;
  final Color primaryText;
  final Color secondaryText;

  @override
  Widget build(BuildContext context) {
    final cat = AqiCategory.tryFromAqi(value);
    final valColor = cat?.readableTextColor(brightness) ?? secondaryText;

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: primaryText,
            ),
          ),
          const SizedBox(width: 4),
          Text('AQI', style: TextStyle(fontSize: 11.5, color: secondaryText)),
          const SizedBox(width: 8),
          Text(
            value != null ? '$value' : '—',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: valColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactPollutantText extends StatelessWidget {
  const _CompactPollutantText({
    required this.label,
    required this.value,
    required this.brightness,
    required this.secondaryText,
  });

  final String label;
  final int? value;
  final Brightness brightness;
  final Color secondaryText;

  @override
  Widget build(BuildContext context) {
    final cat = AqiCategory.tryFromAqi(value);
    final valColor = cat?.readableTextColor(brightness) ?? secondaryText;

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: secondaryText,
            ),
          ),
          TextSpan(
            text: value != null ? '$value' : '—',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: valColor,
            ),
          ),
        ],
      ),
    );
  }
}
