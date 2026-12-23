import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// The CityLens AI logo of the redesign (by simadokhan). There are two files
/// with the same drawing: dark lines for light backgrounds, and light lines
/// for dark ones. Both have a transparent background.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96, this.background});

  /// Width and height in logical pixels.
  final double size;

  /// How bright the color behind the logo is. Null: like the app's mode.
  /// The side menu passes dark, because its header is dark in both modes.
  final Brightness? background;

  static const String onLightAsset = 'assets/branding/citylens_logo.png';
  static const String onDarkAsset = 'assets/branding/citylens_logo_dark.png';

  /// The drawing fills only the middle of the image file. Without this scale
  /// it would look much smaller than [size]; what is cut off is transparent.
  static const double _imageScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final imageSize = size * _imageScale;
    final brightness = background ?? Theme.of(context).brightness;
    final asset = brightness == Brightness.dark ? onDarkAsset : onLightAsset;
    return SizedBox.square(
      dimension: size,
      child: OverflowBox(
        maxWidth: imageSize,
        maxHeight: imageSize,
        // AnimatedSwitcher fades from the old child to the new one. It sees
        // a "new" child when the key changes, so the key is the file name.
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: Image.asset(
            asset,
            key: ValueKey(asset),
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
      ),
    );
  }
}
