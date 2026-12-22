import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The OpenStreetMap settings for EVERY map in the app (S-5, S-8, the
/// resident's map picker, later the village map). Keep them in this one
/// place, so all maps follow the OSM tile usage policy (PRD section 11,
/// R-13): free tiles, no API key, the app identifies itself, and the
/// "© OpenStreetMap" attribution is always visible.
///
/// Usage inside a FlutterMap:
/// ```dart
/// FlutterMap(
///   options: ...,
///   children: [osmTileLayer(), /* markers */, osmAttribution()],
/// )
/// ```
abstract final class OsmTiles {
  static const String urlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Sent as the User-Agent; the OSM policy asks every app to identify
  /// itself. Same as the app ID.
  static const String userAgentPackageName = 'com.citylensai.app';

  /// A data source name, so it is not translated.
  static const String attribution = '© OpenStreetMap contributors';
}

/// The map background (OpenStreetMap tiles).
///
/// [errorTileCallback] (optional) is called when a tile fails to load, for
/// example to show "the map did not load" with a retry button (S-2, US-4).
///
/// OpenStreetMap has light tiles only. In dark mode the same tiles are drawn
/// with inverted colors, so a map does not glare at night.
Widget osmTileLayer({ErrorTileCallBack? errorTileCallback}) => Builder(
  builder: (context) {
    final tiles = TileLayer(
      urlTemplate: OsmTiles.urlTemplate,
      userAgentPackageName: OsmTiles.userAgentPackageName,
      errorTileCallback: errorTileCallback,
    );
    return Theme.of(context).brightness == Brightness.dark
        ? darkModeTilesContainerBuilder(context, tiles)
        : tiles;
  },
);

/// The color of a map while its tiles are loading.
Color mapBackground(BuildContext context) => context.appColors.tealTint;

/// The attribution the OpenStreetMap license requires. Put it LAST in the
/// map's children, so markers never cover it.
Widget osmAttribution() => Builder(
  builder: (context) => SimpleAttributionLayer.singleLink(
    text: OsmTiles.attribution,
    backgroundColor: Theme.of(context).colorScheme.surface,
    foregroundColor: Theme.of(context).colorScheme.onSurface,
  ),
);
