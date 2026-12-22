import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/osm_layers.dart';

/// The live map of the ops room (S-8, FR-24): one marker per issue, colored
/// by severity, with the type icon. Urgent issues get an amber ring.
///
/// The camera fits all [issues] when the map is built. The parent gives the
/// map a new key when the filter changes, so it fits the new set again.
class OpsIssuesMap extends StatelessWidget {
  const OpsIssuesMap({
    super.key,
    required this.issues,
    required this.onIssueTap,
    this.height = 280,
  });

  /// Must not be empty.
  final List<Issue> issues;
  final ValueChanged<Issue> onIssueTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final points = [for (final i in issues) LatLng(i.lat, i.lng)];
    final single = points.length == 1;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            backgroundColor: mapBackground(context),
            // One issue: center on it. Several: fit them all on the map.
            initialCenter: points.first,
            initialZoom: 16,
            initialCameraFit: single
                ? null
                : CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.all(40),
                    maxZoom: 17,
                  ),
            // No rotation: north stays up, which is easier to read.
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            osmTileLayer(),
            MarkerLayer(
              markers: [
                // Urgent last, so they are drawn on top.
                for (final issue in [
                  ...issues.where((i) => !i.isUrgent),
                  ...issues.where((i) => i.isUrgent),
                ])
                  Marker(
                    point: LatLng(issue.lat, issue.lng),
                    // 48 x 48: the minimum touch target.
                    width: 48,
                    height: 48,
                    child: _IssueMarker(
                      issue: issue,
                      onTap: () => onIssueTap(issue),
                    ),
                  ),
              ],
            ),
            osmAttribution(),
          ],
        ),
      ),
    );
  }
}

class _IssueMarker extends StatelessWidget {
  const _IssueMarker({required this.issue, required this.onTap});

  final Issue issue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return Semantics(
      button: true,
      label:
          '${issue.type.label(l10n)}, ${l10n.severityValue(issue.severity)}'
          '${issue.isUrgent ? ', ${l10n.urgentBadge}' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.severityColor(issue.severity),
              border: Border.all(
                color: issue.isUrgent ? colors.amber : Colors.white,
                width: issue.isUrgent ? 4 : 2,
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 3, color: Color(0x55000000)),
              ],
            ),
            child: Icon(
              issue.type.icon,
              size: 20,
              color: colors.onSeverityColor(issue.severity),
            ),
          ),
        ),
      ),
    );
  }
}
