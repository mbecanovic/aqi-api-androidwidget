import 'package:material_ui/material_ui.dart';

class AquariusColors {
  AquariusColors._();

  // Brand palette inspired by the Aquarius logo
  static const Color primary = Color(0xFF00574F);
  static const Color secondary = Color(0xFF0D9488);

  static const Color lightBackground = Color(0xFFFAF7F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF2ECE3);
  static const Color lightBorder = Color(0xFFE6DFD4);

  static const Color darkBackground = Color(0xFF101918);
  static const Color darkSurface = Color(0xFF192724);
  static const Color darkSurfaceVariant = Color(0xFF21332F);
  static const Color darkBorder = Color(0xFF2B403B);

  static const Color primaryTextLight = Color(0xFF18212B);
  static const Color secondaryTextLight = Color(0xFF64748B);

  static const Color primaryTextDark = Color(0xFFF1F5F4);
  static const Color secondaryTextDark = Color(0xFF9FB0AC);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AquariusColors.primary,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD0EBE7),
      onPrimaryContainer: Color(0xFF003832),
      secondary: AquariusColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFD6F3EE),
      onSecondaryContainer: Color(0xFF003D37),
      surface: AquariusColors.lightSurface,
      onSurface: AquariusColors.primaryTextLight,
      surfaceContainerHighest: AquariusColors.lightSurfaceVariant,
      onSurfaceVariant: AquariusColors.secondaryTextLight,
      outline: AquariusColors.lightBorder,
      outlineVariant: AquariusColors.lightBorder,
      error: Color(0xFFCC0033),
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AquariusColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AquariusColors.lightBackground,
        foregroundColor: AquariusColors.primaryTextLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AquariusColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AquariusColors.lightBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AquariusColors.lightSurface,
        indicatorColor: const Color(0xFFD0EBE7),
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AquariusColors.primary
                : AquariusColors.secondaryTextLight,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AquariusColors.primary
                : AquariusColors.secondaryTextLight,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AquariusColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AquariusColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AquariusColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AquariusColors.primary,
            width: 1.5,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AquariusColors.lightBorder,
        thickness: 1,
      ),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF2DD4BF),
      onPrimary: Color(0xFF003731),
      primaryContainer: Color(0xFF00574F),
      onPrimaryContainer: Color(0xFFD0EBE7),
      secondary: AquariusColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFF0E4A44),
      onSecondaryContainer: Color(0xFFD6F3EE),
      surface: AquariusColors.darkSurface,
      onSurface: AquariusColors.primaryTextDark,
      surfaceContainerHighest: AquariusColors.darkSurfaceVariant,
      onSurfaceVariant: AquariusColors.secondaryTextDark,
      outline: AquariusColors.darkBorder,
      outlineVariant: AquariusColors.darkBorder,
      error: Color(0xFFFF6B8B),
      onError: Color(0xFF470011),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AquariusColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AquariusColors.darkBackground,
        foregroundColor: AquariusColors.primaryTextDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AquariusColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AquariusColors.darkBorder, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AquariusColors.darkSurface,
        indicatorColor: const Color(0xFF0E4A44),
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? const Color(0xFF5EEAD4)
                : AquariusColors.secondaryTextDark,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? const Color(0xFF5EEAD4)
                : AquariusColors.secondaryTextDark,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AquariusColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AquariusColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AquariusColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AquariusColors.darkBorder,
        thickness: 1,
      ),
    );
  }
}
