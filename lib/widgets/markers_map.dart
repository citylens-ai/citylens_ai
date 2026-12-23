import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'osm_layers.dart';

/// An OpenStreetMap map that opens with every marker fully visible (S-2, S-8).
///
/// [CameraFit] fits the POINTS, so the room for the marker around each point
/// is added here. The credit of OpenStreetMap is drawn above the markers and
/// takes its own strip at the bottom: without that extra room it covers the
/// lowest markers.
///
/// When [points] or the size of the map change (the location or new issues
/// arrive after the first frame, a notice takes some of the height), the map
/// fits them again, unless the user has already moved it.
class MarkersMap extends StatefulWidget {
  const MarkersMap({
    super.key,
    required this.points,
    required this.markerSize,
    required this.layers,
    this.onTileError,
    this.interactionOptions = const InteractionOptions(),
  });

  /// Where the markers are. Must not be empty.
  final List<LatLng> points;

  /// Width and height of the biggest marker, centered on its point.
  final double markerSize;

  /// Lines and markers, above the tiles and below the credit.
  final List<Widget> layers;

  final ErrorTileCallBack? onTileError;
  final InteractionOptions interactionOptions;

  @override
  State<MarkersMap> createState() => _MarkersMapState();
}

class _MarkersMapState extends State<MarkersMap> {
  /// Free space between a marker and the edge of the map.
  static const double _gap = 8;

  final MapController _controller = MapController();
  bool _movedByUser = false;
  Size? _size;

  @override
  void didUpdateWidget(MarkersMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (setEquals(oldWidget.points.toSet(), widget.points.toSet())) return;
    _fitAgain();
  }

  void _fitAgain() {
    // The map can move only after this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _movedByUser) return;
      _controller.fitCamera(_fit(context.size!.width));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  CameraFit _fit(double width) {
    final side = widget.markerSize / 2 + _gap;
    return CameraFit.coordinates(
      coordinates: widget.points,
      padding: EdgeInsets.fromLTRB(
        side,
        side,
        side,
        side + osmAttributionHeight(context, width),
      ),
      // One place: show some streets around it. Close markers: zoom in more,
      // so they cover each other less.
      maxZoom: widget.points.toSet().length == 1 ? 16 : 18,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (_size != null && _size != constraints.biggest) _fitAgain();
      _size = constraints.biggest;
      return FlutterMap(
        mapController: _controller,
        options: MapOptions(
          backgroundColor: mapBackground(context),
          initialCameraFit: _fit(constraints.maxWidth),
          interactionOptions: widget.interactionOptions,
          onPositionChanged: (_, hasGesture) {
            if (hasGesture) _movedByUser = true;
          },
        ),
        children: [
          osmTileLayer(errorTileCallback: widget.onTileError),
          ...widget.layers,
          // Last, so markers never cover it (OSM license).
          osmAttribution(),
        ],
      );
    },
  );
}
