import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// The approved CityLens AI logo, automatically switching between Light Mode
/// (`citylens_logo.png`) and Dark Mode (`citylens_logo_dark.png`) with a smooth
/// crossfade and zero border or enclosing box.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 112});

  /// Width and height in logical pixels.
  final double size;

  static const String lightAssetPath = 'assets/branding/citylens_logo.png';
  static const String darkAssetPath = 'assets/branding/citylens_logo_dark.png';

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final path = isDark ? darkAssetPath : lightAssetPath;

    return SizedBox(
      width: size,
      height: size,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeOutCubic,
        child: Image.asset(
          path,
          key: ValueKey<bool>(isDark),
          width: size,
          height: size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          semanticLabel: l10n?.appLogoLabel ?? 'CityLens AI',
        ),
      ),
    );
  }
}
