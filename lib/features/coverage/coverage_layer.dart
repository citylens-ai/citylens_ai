import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../ops_room/recent_days.dart';
import '../report/geohash.dart';
import 'coverage_repository.dart';

/// How long ago an area was scanned (FR-37), in whole days of the calendar.
enum CoverageAge {
  /// Up to 7 days.
  recent,

  /// 8 to 14 days.
  aging,

  /// More than 14 days.
  old;

  static CoverageAge of(DateTime scannedAt, DateTime now) =>
      switch (calendarDaysAgo(scannedAt, now)) {
        <= 7 => recent,
        <= 14 => aging,
        _ => old,
      };

  Color color(AppColors colors) => switch (this) {
    recent => colors.statusFixed.accent,
    aging => colors.severityColor(3),
    old => colors.severityColor(5),
  };

  /// The frame is different too, so the meaning does not depend on a color:
  /// a full line, dashes, dots.
  StrokePattern get frame => switch (this) {
    recent => const StrokePattern.solid(),
    aging => StrokePattern.dashed(segments: const [8, 6]),
    old => const StrokePattern.dotted(spacingFactor: 2),
  };
}

/// One area, ready to be drawn.
class CoverageArea {
  const CoverageArea({required this.age, required this.corners});

  final CoverageAge age;
  final List<LatLng> corners;
}

/// The areas of [cells]. What is not a cell is left out.
List<CoverageArea> groupByAge(Iterable<CoverageCell> cells, DateTime now) => [
  for (final cell in cells)
    if (cellOf(cell.geohash) case final place?)
      CoverageArea(
        age: CoverageAge.of(cell.lastScannedAt, now),
        corners: _corners(place),
      ),
];

/// A little smaller than the cell, so the frames of neighbours do not lie on
/// each other.
List<LatLng> _corners(
  ({double lat, double lng, double height, double width}) cell,
) {
  final north = cell.height * 0.46, east = cell.width * 0.46;
  return [
    LatLng(cell.lat - north, cell.lng - east),
    LatLng(cell.lat - north, cell.lng + east),
    LatLng(cell.lat + north, cell.lng + east),
    LatLng(cell.lat + north, cell.lng - east),
  ];
}

const double coverageFill = 0.4;

/// The coverage map (FR-37), below the markers of S-8.
class CoverageLayer extends StatelessWidget {
  const CoverageLayer({super.key, required this.areas});

  final List<CoverageArea> areas;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return PolygonLayer(
      // The corners are exact already.
      simplificationTolerance: 0,
      polygons: [
        for (final area in areas)
          Polygon(
            points: area.corners,
            color: area.age.color(colors).withValues(alpha: coverageFill),
            borderColor: colors.primaryInk,
            borderStrokeWidth: 2,
            pattern: area.age.frame,
          ),
      ],
    );
  }
}
