import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'route_planner.dart';
import '../../widgets/osm_layers.dart';

/// The small map on S-2 (FR-12): the start point, the numbered stops in the
/// same order as the list, and straight lines between them (the real roads
/// are in the navigation app).
///
/// When map tiles fail to load (no network, OSM refused), a message with
/// "Try again" covers the map; the ordered list below stays (US-4).
class RouteMap extends StatefulWidget {
  const RouteMap({
    super.key,
    required this.plan,
    required this.onStopTap,
    this.height = 220,
  });

  final RoutePlan plan;
  final void Function(RouteStop stop) onStopTap;
  final double height;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  bool _tilesFailed = false;

  /// A new key makes FlutterMap load all tiles again ("Try again").
  int _attempt = 0;

  void _onTileError(TileImage tile, Object error, StackTrace? stack) {
    // Called during the map's build: change the state after the frame.
    if (_tilesFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tilesFailed = true);
    });
  }

  void _retry() => setState(() {
    _tilesFailed = false;
    _attempt++;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = widget.plan;
    final points = [
      plan.start.point,
      for (final stop in plan.stops) issuePoint(stop.issue),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              key: ValueKey(_attempt),
              options: MapOptions(
                backgroundColor: mapBackground(context),
                // Everything on screen, with room for the markers.
                initialCameraFit: points.length < 2
                    ? null
                    : CameraFit.coordinates(
                        coordinates: points,
                        padding: const EdgeInsets.all(32),
                        maxZoom: 17,
                      ),
                initialCenter: points.first,
                initialZoom: 16,
              ),
              children: [
                osmTileLayer(errorTileCallback: _onTileError),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: points,
                      strokeWidth: 3,
                      color: theme.colorScheme.primary.withValues(alpha: 0.7),
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: plan.start.point,
                      width: 36,
                      height: 36,
                      child: Semantics(
                        label: l10n.routeStartLabel,
                        child: CircleAvatar(
                          backgroundColor: theme.colorScheme.secondary,
                          foregroundColor: theme.colorScheme.onSecondary,
                          child: Icon(
                            plan.start.fromDepot
                                ? Icons.warehouse_outlined
                                : Icons.my_location,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    for (final stop in plan.stops)
                      Marker(
                        point: issuePoint(stop.issue),
                        // 48 x 48: the minimum touch target; the circle
                        // inside is smaller.
                        width: 48,
                        height: 48,
                        child: GestureDetector(
                          onTap: () => widget.onStopTap(stop),
                          behavior: HitTestBehavior.opaque,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: stop.issue.isUrgent
                                ? theme.colorScheme.error
                                : theme.colorScheme.primary,
                            foregroundColor: stop.issue.isUrgent
                                ? theme.colorScheme.onError
                                : theme.colorScheme.onPrimary,
                            child: Text(
                              '${stop.number}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                // Last, so markers never cover it (OSM license).
                osmAttribution(),
              ],
            ),
            if (_tilesFailed)
              Positioned.fill(
                child: ColoredBox(
                  color: theme.colorScheme.surface.withValues(alpha: 0.92),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.mapLoadFailed,
                            style: theme.textTheme.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _retry,
                            child: Text(l10n.tryAgain),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
