import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../location/village.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/osm_layers.dart';

/// Map location picker, a sub-screen of S-6 (FR-6, and US-1 when there is
/// no location permission).
///
/// The pin stays in the middle of the screen and the resident moves the map
/// under it: this is more precise with a finger than tapping a small point.
/// "Confirm location" returns the point under the pin with Navigator.pop.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initial});

  /// Where the map starts: the device location, or null to start at the
  /// village centre.
  final LatLng? initial;

  /// Opens the picker and waits. Returns the chosen point, or null when the
  /// resident went back without confirming.
  static Future<LatLng?> open(BuildContext context, {LatLng? initial}) =>
      Navigator.push<LatLng>(
        context,
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(initial: initial),
        ),
      );

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  /// Size of the pin icon. Its tip is at the bottom centre of the icon.
  static const double _pinSize = 48;

  /// The point under the pin; updated while the map moves.
  late LatLng _center = widget.initial ?? villageCenter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: GradientAppBar(title: Text(l10n.pickLocationTitle)),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              backgroundColor: mapBackground(context),
              initialCenter: _center,
              // Close up on a known location; wider at the village centre.
              initialZoom: widget.initial == null ? 15 : 18,
              maxZoom: 19,
              // No rotation: a turned map confuses more than it helps here.
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              // Called on every move. No setState: nothing on screen
              // changes, we only remember the point for "Confirm".
              onPositionChanged: (camera, _) => _center = camera.center,
            ),
            children: [osmTileLayer(), osmAttribution()],
          ),
          // The fixed pin. IgnorePointer lets drags pass to the map, and the
          // shift up puts the tip of the pin (not its middle) on the centre.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -_pinSize / 2),
                child: Icon(
                  Icons.location_on,
                  size: _pinSize,
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 12,
            start: 12,
            end: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  l10n.pickLocationHint,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, _center),
            icon: const Icon(Icons.check),
            label: Text(l10n.confirmLocation),
          ),
        ),
      ),
    );
  }
}
