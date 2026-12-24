import 'package:material_ui/material_ui.dart';

/// Official WAQI / US-EPA 6-level AQI classification in Serbian (Latin).
enum AqiCategory {
  good(
    minAqi: 0,
    maxAqi: 50,
    label: 'Dobar',
    rangeLabel: '0 – 50',
    description: 'Kvalitet vazduha je zadovoljavajući i ne predstavlja rizik po zdravlje.',
    color: Color(0xFF009966),
    lightTextColor: Color(0xFF007A52),
    darkTextColor: Color(0xFF34D399),
    lightBadgeBg: Color(0xFFD9F3E8),
    lightBadgeText: Color(0xFF005C3D),
    darkBadgeBg: Color(0xFF0E3B2C),
    darkBadgeText: Color(0xFF6EE7B7),
  ),
  moderate(
    minAqi: 51,
    maxAqi: 100,
    label: 'Umeren',
    rangeLabel: '51 – 100',
    description: 'Kvalitet vazduha je prihvatljiv; izuzetno osetljive osobe mogu osetiti blage tegobe.',
    color: Color(0xFFFFDE33),
    lightTextColor: Color(0xFF946800),
    darkTextColor: Color(0xFFFFDE33),
    lightBadgeBg: Color(0xFFFFF3BF),
    lightBadgeText: Color(0xFF5C4300),
    darkBadgeBg: Color(0xFF3E3510),
    darkBadgeText: Color(0xFFFFEA70),
  ),
  unhealthyForSensitive(
    minAqi: 101,
    maxAqi: 150,
    label: 'Nezdrav za osetljive grupe',
    rangeLabel: '101 – 150',
    description: 'Osetljive grupe (deca, stariji, osobe sa respiratornim tegobama) treba da smanje duži boravak napolju.',
    color: Color(0xFFFF9933),
    lightTextColor: Color(0xFFC25700),
    darkTextColor: Color(0xFFFFA94D),
    lightBadgeBg: Color(0xFFFFE4CC),
    lightBadgeText: Color(0xFF7A3500),
    darkBadgeBg: Color(0xFF42270E),
    darkBadgeText: Color(0xFFFFBA73),
  ),
  unhealthy(
    minAqi: 151,
    maxAqi: 200,
    label: 'Nezdrav',
    rangeLabel: '151 – 200',
    description: 'Svako može osetiti zdravstvene posledice; osetljive grupe mogu imati ozbiljnije tegobe.',
    color: Color(0xFFCC0033),
    lightTextColor: Color(0xFFB8002E),
    darkTextColor: Color(0xFFFF6B8B),
    lightBadgeBg: Color(0xFFFCD9E2),
    lightBadgeText: Color(0xFF7A001E),
    darkBadgeBg: Color(0xFF471220),
    darkBadgeText: Color(0xFFFF8FA6),
  ),
  veryUnhealthy(
    minAqi: 201,
    maxAqi: 300,
    label: 'Veoma nezdrav',
    rangeLabel: '201 – 300',
    description: 'Zdravstveno upozorenje: povećan rizik za čitavu populaciju. Izbegavajte fizičku aktivnost napolju.',
    color: Color(0xFF660099),
    lightTextColor: Color(0xFF660099),
    darkTextColor: Color(0xFFD28EFF),
    lightBadgeBg: Color(0xFFEDD9F7),
    lightBadgeText: Color(0xFF4A0070),
    darkBadgeBg: Color(0xFF331447),
    darkBadgeText: Color(0xFFE0B0FF),
  ),
  hazardous(
    minAqi: 301,
    maxAqi: null,
    label: 'Opasan',
    rangeLabel: '301+',
    description: 'Vanredno stanje po zdravlje: čitava populacija je pod ozbiljnim rizikom. Ostanite u zatvorenom.',
    color: Color(0xFF7E0023),
    lightTextColor: Color(0xFF7E0023),
    darkTextColor: Color(0xFFFF7A97),
    lightBadgeBg: Color(0xFFF5D6DF),
    lightBadgeText: Color(0xFF5C0019),
    darkBadgeBg: Color(0xFF45101F),
    darkBadgeText: Color(0xFFFF9DB2),
  );

  const AqiCategory({
    required this.minAqi,
    required this.maxAqi,
    required this.label,
    required this.rangeLabel,
    required this.description,
    required this.color,
    required this.lightTextColor,
    required this.darkTextColor,
    required this.lightBadgeBg,
    required this.lightBadgeText,
    required this.darkBadgeBg,
    required this.darkBadgeText,
  });

  final int minAqi;
  final int? maxAqi;
  final String label;
  final String rangeLabel;
  final String description;
  final Color color;
  final Color lightTextColor;
  final Color darkTextColor;
  final Color lightBadgeBg;
  final Color darkBadgeBg;
  final Color lightBadgeText;
  final Color darkBadgeText;

  Color readableTextColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkTextColor : lightTextColor;

  Color badgeBackgroundColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkBadgeBg : lightBadgeBg;

  Color badgeTextColor(Brightness brightness) =>
      brightness == Brightness.dark ? darkBadgeText : lightBadgeText;

  /// Classifies an integer AQI value into one of the six official categories.
  /// Negative values are treated as [good] (0).
  static AqiCategory fromAqi(int aqi) {
    if (aqi <= 50) return AqiCategory.good;
    if (aqi <= 100) return AqiCategory.moderate;
    if (aqi <= 150) return AqiCategory.unhealthyForSensitive;
    if (aqi <= 200) return AqiCategory.unhealthy;
    if (aqi <= 300) return AqiCategory.veryUnhealthy;
    return AqiCategory.hazardous;
  }

  /// Classifies a nullable AQI value, returning null when unavailable.
  static AqiCategory? tryFromAqi(int? aqi) {
    if (aqi == null) return null;
    return fromAqi(aqi);
  }
}
