import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/markers_map.dart';

/// The live map of the ops room (S-8, FR-24): one marker per issue, colored
/// by severity, with the severity number. Urgent issues get a terracotta ring.
/// The type is in the spoken label, in the list and in the card of the issue.
///
/// [MarkersMap] fits all [issues] when the map opens. The parent gives the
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

  /// 48 x 48: the minimum touch target. The circle inside is smaller.
  static const double _markerSize = 48;

  /// From the bottom to the top: where markers overlap, the most severe one
  /// is visible, and urgent issues are above all the others.
  static List<Issue> markerOrder(Iterable<Issue> issues) {
    final order = issues.toList();
    // mergeSort keeps the order of equal issues; List.sort may not.
    mergeSort(
      order,
      compare: (a, b) => a.isUrgent == b.isUrgent
          ? a.severity.compareTo(b.severity)
          : (a.isUrgent ? 1 : -1),
    );
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final points = [for (final i in issues) LatLng(i.lat, i.lng)];

    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
      // Above the map: a border under it would be covered by the tiles.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.appColors.cardBorder),
      ),
      child: SizedBox.expand(
        child: MarkersMap(
          points: points,
          markerSize: _markerSize,
          // No rotation: north stays up, which is easier to read.
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
          layers: [
            MarkerLayer(
              markers: [
                for (final issue in markerOrder(issues))
                  Marker(
                    point: LatLng(issue.lat, issue.lng),
                    width: _markerSize,
                    height: _markerSize,
                    child: _IssueMarker(
                      issue: issue,
                      onTap: () => onIssueTap(issue),
                    ),
                  ),
              ],
            ),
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
                color: issue.isUrgent ? colors.amber : mapMarkerRing,
                width: issue.isUrgent ? 4 : 2,
              ),
              boxShadow: const [
                BoxShadow(blurRadius: 3, color: mapMarkerShadow),
              ],
            ),
            // The spoken label above already has the severity.
            child: ExcludeSemantics(
              // FittedBox: very large text shrinks to the circle.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${issue.severity}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.onSeverityColor(issue.severity),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
