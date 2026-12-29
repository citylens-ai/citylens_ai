import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../location/village.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/osm_layers.dart';
import '../../widgets/round_surface.dart';
import 'coordinates_text.dart';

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
  static const double _minZoom = 3;
  static const double _maxZoom = 19;

  final MapController _map = MapController();

  /// The point under the pin. A ValueNotifier: while the map moves, only the
  /// coordinates are drawn again, not the whole screen.
  late final ValueNotifier<LatLng> _center = ValueNotifier(
    widget.initial ?? villageCenter,
  );

  @override
  void dispose() {
    _center.dispose();
    _map.dispose();
    super.dispose();
  }

  void _zoomBy(double step) => _map.move(
    _map.camera.center,
    (_map.camera.zoom + step).clamp(_minZoom, _maxZoom),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // The map is under the status bar, so its icons need a color that fits
    // the map (there is no AppBar to choose it).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              // One spoken label. The gestures of the map have no name of their
              // own; with a screen reader the buttons below zoom.
              child: Semantics(
                container: true,
                image: true,
                label: AppLocalizations.of(context).pickLocationMapLabel,
                excludeSemantics: true,
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    backgroundColor: mapBackground(context),
                    initialCenter: _center.value,
                    // Close up on a known location; wider at the village centre.
                    initialZoom: widget.initial == null ? 15 : 18,
                    minZoom: _minZoom,
                    maxZoom: _maxZoom,
                    // No rotation: a turned map confuses more than it helps.
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onPositionChanged: (camera, _) =>
                        _center.value = camera.center,
                  ),
                  children: [osmTileLayer()],
                ),
              ),
            ),
            // The fixed pin. IgnorePointer lets drags pass to the map, and the
            // shift up puts the tip of the pin (not its middle) on the centre.
            Positioned.fill(
              child: IgnorePointer(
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
            ),
            Positioned.fill(
              child: SafeArea(
                minimum: const EdgeInsets.all(12),
                child: _Controls(
                  center: _center,
                  onZoomIn: () => _zoomBy(1),
                  onZoomOut: () => _zoomBy(-1),
                  onConfirm: () => Navigator.pop(context, _center.value),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything above the map: "back" and the instruction at the top, the zoom
/// buttons at the side, the credit and the confirm card at the bottom.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.center,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onConfirm,
  });

  final ValueListenable<LatLng> center;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return IconTheme.merge(
      data: IconThemeData(color: colors.primaryInk),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RoundSurface(child: BackButton()),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          namesRoute: true,
                          child: Text(
                            l10n.pickLocationTitle,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          l10n.pickLocationHint,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RoundSurface(
                    child: IconButton(
                      tooltip: l10n.zoomIn,
                      icon: const Icon(Icons.add),
                      onPressed: onZoomIn,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RoundSurface(
                    child: IconButton(
                      tooltip: l10n.zoomOut,
                      icon: const Icon(Icons.remove),
                      onPressed: onZoomOut,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Above the card, so the card never covers it (OSM license).
          osmAttribution(),
          const SizedBox(height: 4),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pin_drop_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: ValueListenableBuilder(
                            valueListenable: center,
                            builder: (context, point, _) =>
                                CoordinatesText(point),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: l10n.confirmLocation,
                    icon: Icons.check,
                    onPressed: onConfirm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
