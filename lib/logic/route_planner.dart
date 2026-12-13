// The daily route, computed on the device (SF-4: FR-12, FR-13).
// PRD section 11, "חישוב סדר העצירות במכשיר":
//   1. Start at the device location, or at the depot when there is none.
//   2. Nearest neighbour by air distance (Haversine); urgent issues first.
//   3. Improve the order with 2-opt until nothing improves.
//   4. Road distance = air distance x 1.3; time at 25 km/h + 15 min a stop.
//
// Pure Dart: no Flutter, no Firestore, no clock (the time is a parameter),
// so every rule here is unit tested.

import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../location/village.dart';
import '../models/issue.dart';
import 'priority.dart';

/// At most this many stops in the daily route (FR-13).
const int maxRouteStops = 15;

/// Streets are not straight: road distance = air distance x this.
const double roadFactor = 1.3;

/// Average driving speed in the village.
const double averageSpeedKmh = 25;

/// Work time at each stop.
const int minutesPerStop = 15;

/// Air distance between two points in metres (Haversine formula).
double haversineMeters(LatLng a, LatLng b) {
  const earthRadiusMeters = 6371000.0;
  double rad(double degrees) => degrees * pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(rad(a.latitude)) * cos(rad(b.latitude)) * pow(sin(dLng / 2), 2);
  return 2 * earthRadiusMeters * asin(min(1.0, sqrt(h)));
}

/// The issue's location as a map point.
LatLng issuePoint(Issue issue) => LatLng(issue.lat, issue.lng);

/// True for the statuses that belong in a route: received and planned.
bool isOpenIssue(Issue issue) =>
    issue.status == IssueStatus.received || issue.status == IssueStatus.planned;

/// The priority score of [issue] on [now] (PRD formula, FR-13). Computed
/// here and not read from the stored field, because the waiting days
/// change every day.
int routeScore(Issue issue, DateTime now) => priorityScore(
  severity: issue.severity,
  reportersCount: issue.reportersCount,
  waitingDays: issue.waitingDaysOn(now),
  nearSensitivePlace: issue.nearSensitivePlace,
  rainTomorrow: issue.rainTomorrow,
);

/// The issues for today's route: only open ones; urgent first, then the
/// highest score; at most [maxStops]. Ties: the older issue first, then the
/// id, so the same data always gives the same route.
List<Issue> selectRouteIssues(
  Iterable<Issue> issues,
  DateTime now, {
  int maxStops = maxRouteStops,
}) {
  final open = issues.where(isOpenIssue).toList();
  final scores = {for (final issue in open) issue.id: routeScore(issue, now)};
  open.sort((a, b) {
    if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
    final byScore = scores[b.id]!.compareTo(scores[a.id]!);
    if (byScore != 0) return byScore;
    final byAge = a.createdAt.compareTo(b.createdAt);
    return byAge != 0 ? byAge : a.id.compareTo(b.id);
  });
  return open.take(maxStops).toList();
}

/// Where the route starts.
class RouteStart {
  const RouteStart(this.point, {required this.fromDepot});

  final LatLng point;

  /// True when the device location was not used (none, or not in the
  /// village): S-2 then says so (US-4).
  final bool fromDepot;
}

/// The device location when it is in the village, else the depot (PRD 1.4:
/// more than [maxStartDistanceKm] from the village centre counts as "not in
/// the village").
RouteStart routeStart(LatLng? device) {
  if (device == null ||
      haversineMeters(device, villageCenter) > maxStartDistanceKm * 1000) {
    return const RouteStart(depot, fromDepot: true);
  }
  return RouteStart(device, fromDepot: false);
}

/// One stop of the route (the RouteStop entity in the PRD data model).
class RouteStop {
  const RouteStop({
    required this.number,
    required this.issue,
    required this.legKm,
    required this.etaMinutes,
  });

  /// 1, 2, 3... in driving order.
  final int number;
  final Issue issue;

  /// Road distance from the previous stop (or from the start).
  final double legKm;

  /// Minutes from the start until arriving here: driving plus the work at
  /// the stops before.
  final int etaMinutes;
}

/// The computed route: the stops in order and the totals (FR-12).
class RoutePlan {
  const RoutePlan({
    required this.start,
    required this.stops,
    required this.totalKm,
    required this.totalMinutes,
  });

  final RouteStart start;
  final List<RouteStop> stops;

  /// Estimated road distance (air x [roadFactor]).
  final double totalKm;

  /// Driving at [averageSpeedKmh] plus [minutesPerStop] for every stop.
  final int totalMinutes;
}

/// Orders [issues] from [start]: urgent ones first, each group by nearest
/// neighbour and then 2-opt. The route ends at the last stop (it does not
/// return to the start).
RoutePlan planRoute(RouteStart start, List<Issue> issues) {
  final urgent = _improve(
    start.point,
    _nearestNeighbour(start.point, issues.where((i) => i.isUrgent).toList()),
  );
  final urgentEnd = urgent.isEmpty ? start.point : issuePoint(urgent.last);
  final others = _improve(
    urgentEnd,
    _nearestNeighbour(urgentEnd, issues.where((i) => !i.isUrgent).toList()),
  );

  final stops = <RouteStop>[];
  var previous = start.point;
  var airMeters = 0.0;
  for (final issue in [...urgent, ...others]) {
    final legMeters = haversineMeters(previous, issuePoint(issue));
    airMeters += legMeters;
    stops.add(
      RouteStop(
        number: stops.length + 1,
        issue: issue,
        legKm: legMeters / 1000 * roadFactor,
        etaMinutes: _minutes(airMeters / 1000 * roadFactor, stops.length),
      ),
    );
    previous = issuePoint(issue);
  }
  final totalKm = airMeters / 1000 * roadFactor;
  return RoutePlan(
    start: start,
    stops: stops,
    totalKm: totalKm,
    totalMinutes: _minutes(totalKm, stops.length),
  );
}

int _minutes(double roadKm, int stops) =>
    (roadKm / averageSpeedKmh * 60 + minutesPerStop * stops).round();

/// Always drives to the closest issue not visited yet.
List<Issue> _nearestNeighbour(LatLng from, List<Issue> issues) {
  final left = List.of(issues);
  final order = <Issue>[];
  var here = from;
  while (left.isNotEmpty) {
    var best = 0;
    for (var i = 1; i < left.length; i++) {
      if (haversineMeters(here, issuePoint(left[i])) <
          haversineMeters(here, issuePoint(left[best]))) {
        best = i;
      }
    }
    final next = left.removeAt(best);
    order.add(next);
    here = issuePoint(next);
  }
  return order;
}

/// 2-opt for a path that starts at [from] (fixed) and ends anywhere:
/// reverse a part of the order whenever that makes the path shorter, until
/// no reversal helps. This removes routes that cross themselves.
List<Issue> _improve(LatLng from, List<Issue> order) {
  final route = List.of(order);
  LatLng at(int i) => i == 0 ? from : issuePoint(route[i - 1]);
  double d(int i, int j) => haversineMeters(at(i), at(j));
  final n = route.length; // points 1..n are the stops, 0 is the start
  var improved = true;
  while (improved) {
    improved = false;
    for (var i = 1; i < n; i++) {
      for (var j = i + 1; j <= n; j++) {
        // Reverse the stops i..j: edges (i-1, i) and (j, j+1) change.
        final before = d(i - 1, i) + (j < n ? d(j, j + 1) : 0);
        final after = d(i - 1, j) + (j < n ? d(i, j + 1) : 0);
        if (after < before - 0.01) {
          final reversed = route.sublist(i - 1, j).reversed.toList();
          route.replaceRange(i - 1, j, reversed);
          improved = true;
        }
      }
    }
  }
  return route;
}
