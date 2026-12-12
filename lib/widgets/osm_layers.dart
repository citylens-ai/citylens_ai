import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

// Shared OpenStreetMap settings for every map in the app (PRD section 11:
// flutter_map + OpenStreetMap, free, no API key). Use these two layers in
// each FlutterMap so all maps follow the OSM tile policy the same way.

/// Tells the OSM tile servers which app is asking (their policy requires
/// it). The same as the Android and iOS app id.
const String osmUserAgentPackageName = 'com.citylensai.app';

/// The standard OpenStreetMap tiles.
TileLayer osmTileLayer() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: osmUserAgentPackageName,
);

/// The attribution the OpenStreetMap license requires on every map. A data
/// source name, so it is not translated.
Widget osmAttribution() =>
    SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors');
