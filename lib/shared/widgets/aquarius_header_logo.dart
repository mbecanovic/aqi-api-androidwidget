import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/config/app_constants.dart';

class AquariusHeaderLogo extends StatelessWidget {
  const AquariusHeaderLogo({super.key, this.logoSize = 36, this.fontSize = 24});

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            color: isDark
                ? AquariusColors.darkSurface
                : AquariusColors.lightSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark
                  ? AquariusColors.darkBorder
                  : AquariusColors.lightBorder,
            ),
          ),
          padding: const EdgeInsets.all(3),
          child: Image.asset(
            'assets/branding/aquarius_logo_transparent.png',
            fit: BoxFit.contain,
            semanticLabel: 'Aquarius logo',
          ),
        ),
        const SizedBox(width: 10),
        Text(
          AppConstants.appName,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }
}
