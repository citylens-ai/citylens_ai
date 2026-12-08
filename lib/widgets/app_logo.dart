import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// The CityLens AI logo (map pin with a camera lens and AI corners),
/// drawn from assets/branding/app_icon.svg.
///
/// SVG is a vector format, so one file is sharp at every [size]
/// (the flutter_svg package draws it; Flutter cannot do this by itself).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  /// Width and height in logical pixels.
  final double size;

  static const String assetPath = 'assets/branding/app_icon.svg';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      // Read aloud by screen readers (TalkBack / VoiceOver).
      semanticsLabel: AppLocalizations.of(context).appLogoLabel,
    );
  }
}
