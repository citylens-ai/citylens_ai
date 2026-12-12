import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'osm_layers.dart';

/// A small fixed map with a pin on one issue (S-5, FR-20).
///
/// OpenStreetMap tiles through flutter_map (free, no API key; PRD
/// section 11). The map does not move with the finger, so scrolling the
/// screen over it still scrolls the screen.
class IssueLocationMap extends StatelessWidget {
  const IssueLocationMap({
    super.key,
    required this.lat,
    required this.lng,
    this.height = 160,
  });

  final double lat;
  final double lng;
  final double height;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(lat, lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: point,
            initialZoom: 17,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            // Shared OSM tiles (lib/widgets/osm_layers.dart).
            osmTileLayer(),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 40,
                  height: 40,
                  // The tip of the pin is on the point.
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.location_on,
                    size: 40,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
            // Required by the OpenStreetMap license.
            osmAttribution(),
          ],
        ),
      ),
    );
  }
}
