import 'dart:math' as math;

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

/// The least space between the controls and the edges of the screen.
const double _edge = 12;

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
                minimum: const EdgeInsets.all(_edge),
                child: _Controls(
                  center: _center,
                  insets: MediaQuery.paddingOf(context),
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

/// Everything above the map: "back" and the instruction, the zoom buttons, the
/// credit and the confirm card.
///
/// On a phone held upright they are above and below the pin. On a phone on its
/// side there is not enough height for that, so they are beside the pin.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.center,
    required this.insets,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onConfirm,
  });

  final ValueListenable<LatLng> center;

  /// The system bars and the camera cutout. From outside the SafeArea: inside
  /// it, MediaQuery says 0.
  final EdgeInsets insets;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onConfirm;

  /// Below this height the upright layout does not fit with large text.
  static const double _lowHeight = 420;

  /// The free strip in the middle for the pin (48 px) and a little map.
  static const double _pinStrip = 72;

  @override
  Widget build(BuildContext context) {
    return IconTheme.merge(
      data: IconThemeData(color: context.appColors.primaryInk),
      child: LayoutBuilder(
        builder: (context, box) =>
            box.maxHeight < _lowHeight && box.maxWidth > box.maxHeight
            ? _beside(context)
            : _aboveAndBelow(context),
      ),
    );
  }

  Widget _aboveAndBelow(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Instruction(),
      const SizedBox(height: 8),
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.bottomEnd,
          child: _zoomButtons(context, Axis.vertical),
        ),
      ),
      const SizedBox(height: 8),
      // Above the card, so the card never covers it (OSM license).
      osmAttribution(),
      const SizedBox(height: 4),
      _ConfirmCard(center: center, onConfirm: onConfirm),
    ],
  );

  Widget _beside(BuildContext context) {
    // The pin is in the middle of the screen, but the camera cutout and the
    // navigation bar make this box start and end at different distances from
    // the edges. Each side ends before the strip of the pin.
    final half = (MediaQuery.sizeOf(context).width - _pinStrip) / 2;
    double side(double inset) => half - math.max(inset, _edge);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: side(isRtl ? insets.right : insets.left),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Flexible and scrolling: never an overflow, whatever the size
              // of the text.
              const Flexible(
                child: SingleChildScrollView(child: _Instruction()),
              ),
              osmAttribution(),
            ],
          ),
        ),
        SizedBox(
          width: side(isRtl ? insets.left : insets.right),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: _zoomButtons(context, Axis.horizontal),
              ),
              _ConfirmCard(center: center, onConfirm: onConfirm),
            ],
          ),
        ),
      ],
    );
  }

  Widget _zoomButtons(BuildContext context, Axis direction) {
    final l10n = AppLocalizations.of(context);
    return Flex(
      direction: direction,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        RoundSurface(
          child: IconButton(
            tooltip: l10n.zoomIn,
            icon: const Icon(Icons.add),
            onPressed: onZoomIn,
          ),
        ),
        RoundSurface(
          child: IconButton(
            tooltip: l10n.zoomOut,
            icon: const Icon(Icons.remove),
            onPressed: onZoomOut,
          ),
        ),
      ],
    );
  }
}

/// "Back" and what to do.
class _Instruction extends StatelessWidget {
  const _Instruction();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RoundSurface(child: BackButton()),
        const SizedBox(width: 8),
        Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    namesRoute: true,
                    child: Text(
                      l10n.pickLocationTitle,
                      style: theme.titleMedium,
                    ),
                  ),
                  Text(l10n.pickLocationHint, style: theme.bodyMedium),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The coordinates under the pin and "Confirm location".
class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({required this.center, required this.onConfirm});

  final ValueListenable<LatLng> center;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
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
                      builder: (context, point, _) => CoordinatesText(point),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: AppLocalizations.of(context).confirmLocation,
              icon: Icons.check,
              onPressed: onConfirm,
            ),
          ],
        ),
      ),
    );
  }
}
