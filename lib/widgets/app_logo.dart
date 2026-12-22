import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// The CityLens AI logo of the redesign (by simadokhan): the version with
/// light lines, for dark backgrounds. The app shows its logo only on the
/// brand gradient (S-1 and the side menu), which is dark in both modes, so
/// the version for light backgrounds is not needed.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  /// Width and height in logical pixels.
  final double size;

  static const String assetPath = 'assets/branding/citylens_logo_dark.png';

  /// The drawing fills only the middle of the image file. Without this scale
  /// it would look much smaller than [size]; what is cut off is transparent.
  static const double _imageScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final imageSize = size * _imageScale;
    return SizedBox.square(
      dimension: size,
      child: OverflowBox(
        maxWidth: imageSize,
        maxHeight: imageSize,
        child: Image.asset(
          assetPath,
          width: imageSize,
          height: imageSize,
          // Decodes only the pixels this size needs (the file is 1024 px).
          cacheWidth: (imageSize * MediaQuery.devicePixelRatioOf(context))
              .round(),
          filterQuality: FilterQuality.medium,
          // Read aloud by screen readers (TalkBack / VoiceOver).
          semanticLabel: AppLocalizations.of(context).appLogoLabel,
        ),
      ),
    );
  }
}
