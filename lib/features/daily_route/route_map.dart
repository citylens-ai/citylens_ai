import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'route_planner.dart';
import '../../theme.dart';
import '../../widgets/markers_map.dart';
import '../../widgets/retrying_map.dart';
import 'stop_badge.dart';

/// The map on S-2 (FR-12): the start point, the numbered stops in the
/// same order as the list, and straight lines between them (the real roads
/// are in the navigation app).
///
/// When map tiles fail to load (no network, OSM refused), a message with
/// "Try again" covers the map; the ordered list below stays (US-4).
class RouteMap extends StatelessWidget {
  const RouteMap({
    super.key,
    required this.plan,
    required this.onStopTap,
    this.height,
  });

  final RoutePlan plan;
  final void Function(RouteStop stop) onStopTap;

  /// Null: as tall as the parent allows (S-2, see MapAboveList).
  final double? height;

  /// 48 x 48: the minimum touch target.
  static const double _markerSize = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final points = [
      plan.start.point,
      for (final stop in plan.stops) issuePoint(stop.issue),
    ];

    return RetryingMap(
      height: height,
      builder: (context, onTileError) => MarkersMap(
        points: points,
        markerSize: _markerSize,
        onTileError: onTileError,
        layers: [
          PolylineLayer(
            polylines: [
              Polyline(
                points: points,
                strokeWidth: 4,
                color: theme.colorScheme.primary,
                // An edge, so the line stands out on any map color.
                borderStrokeWidth: 1.5,
                borderColor: context.appColors.surfaceCard,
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
                  width: _markerSize,
                  height: _markerSize,
                  child: Semantics(
                    button: true,
                    label:
                        '${stop.issue.type.label(l10n)}, '
                        '${l10n.severityValue(stop.issue.severity)}'
                        '${stop.issue.isUrgent ? ', ${l10n.urgentBadge}' : ''}',
                    child: GestureDetector(
                      onTap: () => onStopTap(stop),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: StopBadge(
                          number: stop.number,
                          severity: stop.issue.severity,
                          isUrgent: stop.issue.isUrgent,
                          onMap: true,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
