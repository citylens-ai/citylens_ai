import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import '../../widgets/markers_map.dart';
import '../../widgets/retrying_map.dart';

/// The live map of the ops room (S-8, FR-24): one marker per issue, colored
/// by severity, with the severity number. Urgent issues get a terracotta ring.
/// The type is in the spoken label, in the list and in the card of the issue.
///
/// With [forResidents] it is the village map (S-9, FR-33): the icon of the type
/// instead of the number, a small sign for "planned" and another marker for
/// "fixed". "Urgent" is not shown there, it is a decision of the manager.
///
/// [MarkersMap] fits all [issues] when the map opens. The parent gives the
/// map a new key when the filter changes, so it fits the new set again.
class OpsIssuesMap extends StatelessWidget {
  const OpsIssuesMap({
    super.key,
    required this.issues,
    required this.onIssueTap,
    this.height = 280,
    this.forResidents = false,
    this.areas = const [],
    this.areaPoints = const [],
  });

  /// May be empty only when there are [areaPoints].
  final List<Issue> issues;
  final ValueChanged<Issue> onIssueTap;
  final double height;
  final bool forResidents;

  /// Layers below the markers (the coverage map, SF-15), and the places that
  /// have to be visible because of them.
  final List<Widget> areas;
  final List<LatLng> areaPoints;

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

  /// The same for the village map: fixed issues below all open ones, and
  /// "urgent" changes nothing.
  static List<Issue> residentMarkerOrder(Iterable<Issue> issues) {
    final order = issues.toList();
    int rank(Issue issue) =>
        issue.status == IssueStatus.fixed ? 0 : issue.severity;
    mergeSort(order, compare: (a, b) => rank(a).compareTo(rank(b)));
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final i in issues) LatLng(i.lat, i.lng),
      ...areaPoints,
    ];

    return RetryingMap(
      height: height,
      builder: (context, onTileError) => MarkersMap(
        points: points,
        markerSize: _markerSize,
        // No rotation: north stays up, which is easier to read.
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        layers: [
          ...areas,
          MarkerLayer(
            markers: [
              for (final issue
                  in forResidents
                      ? residentMarkerOrder(issues)
                      : markerOrder(issues))
                Marker(
                  point: LatLng(issue.lat, issue.lng),
                  width: _markerSize,
                  height: _markerSize,
                  child: _IssueMarker(
                    issue: issue,
                    forResidents: forResidents,
                    onTap: () => onIssueTap(issue),
                  ),
                ),
            ],
          ),
        ],
        onTileError: onTileError,
      ),
    );
  }
}

class _IssueMarker extends StatelessWidget {
  const _IssueMarker({
    required this.issue,
    required this.forResidents,
    required this.onTap,
  });

  final Issue issue;
  final bool forResidents;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isUrgent = issue.isUrgent && !forResidents;
    return Semantics(
      button: true,
      label: [
        issue.type.label(l10n),
        l10n.severityValue(issue.severity),
        if (forResidents) issue.status.label(l10n),
        if (isUrgent) l10n.urgentBadge,
      ].join(', '),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // The spoken label above already has everything.
        child: ExcludeSemantics(
          child: Center(
            child: forResidents
                ? VillageMarker(issue: issue)
                : _SeverityCircle(severity: issue.severity, isUrgent: isUrgent),
          ),
        ),
      ),
    );
  }
}

/// A circle on the map, above any color of the tiles.
BoxDecoration _markerCircle(Color color, {Color? ring, double width = 2}) =>
    BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: ring ?? mapMarkerRing, width: width),
      boxShadow: const [BoxShadow(blurRadius: 3, color: mapMarkerShadow)],
    );

class _SeverityCircle extends StatelessWidget {
  const _SeverityCircle({required this.severity, required this.isUrgent});

  final int severity;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      width: 36,
      height: 36,
      decoration: _markerCircle(
        colors.severityColor(severity),
        ring: isUrgent ? colors.amber : null,
        width: isUrgent ? 4 : 2,
      ),
      // FittedBox: very large text shrinks to the circle.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$severity',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: colors.onSeverityColor(severity),
          ),
        ),
      ),
    );
  }
}

/// The marker of an issue on the village map (S-9): the type in the color of
/// the severity. "Planned" has a small tool on it, and "fixed" is a check mark,
/// so the status does not depend on a color alone.
class VillageMarker extends StatelessWidget {
  const VillageMarker({super.key, required this.issue});

  final Issue issue;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (issue.status == IssueStatus.fixed) {
      return Container(
        width: 36,
        height: 36,
        decoration: _markerCircle(
          colors.statusFixed.background,
          ring: colors.statusFixed.accent,
          width: 3,
        ),
        child: Icon(
          Icons.check,
          size: 22,
          color: colors.statusFixed.foreground,
        ),
      );
    }
    return SizedBox.square(
      dimension: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: _markerCircle(colors.severityColor(issue.severity)),
            child: Icon(
              issue.type.icon,
              size: 20,
              color: colors.onSeverityColor(issue.severity),
            ),
          ),
          if (issue.status == IssueStatus.planned)
            const PositionedDirectional(top: 0, end: 0, child: PlannedSign()),
        ],
      ),
    );
  }
}

/// The small sign of a planned issue, on its marker and in the legend.
class PlannedSign extends StatelessWidget {
  const PlannedSign({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors.statusPlanned;
    return Container(
      width: 20,
      height: 20,
      decoration: _markerCircle(
        colors.background,
        ring: colors.accent,
        width: 1.5,
      ),
      child: Icon(Icons.build, size: 12, color: colors.foreground),
    );
  }
}
