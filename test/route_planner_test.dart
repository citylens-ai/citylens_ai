// Unit tests for the daily route computed on the device (SF-4: FR-12,
// FR-13; PRD section 11, "חישוב סדר העצירות במכשיר").

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:citylens_ai/location/village.dart';
import 'package:citylens_ai/features/daily_route/route_planner.dart';
import 'package:citylens_ai/models/issue.dart';

final now = DateTime(2026, 12, 13, 8);

/// An open issue at [lat], [lng] (severity 3, one reporter, opened today).
Issue issueAt(
  String id,
  double lat,
  double lng, {
  int severity = 3,
  int reporters = 1,
  int daysAgo = 0,
  bool urgent = false,
  IssueStatus status = IssueStatus.received,
}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: severity,
  status: status,
  lat: lat,
  lng: lng,
  geohash: 'svc614wj8',
  priorityScore: 0, // not used: the route computes the score itself
  reportersCount: reporters,
  createdAt: now.subtract(Duration(days: daysAgo)),
  descriptionHe: '',
  descriptionAr: '',
  isUrgent: urgent,
);

/// A start point in the village, not the depot.
const home = RouteStart(LatLng(32.70, 35.55), fromDepot: false);

List<String> ids(RoutePlan plan) => [for (final s in plan.stops) s.issue.id];

void main() {
  group('haversineMeters', () {
    test('one degree of latitude is about 111.2 km', () {
      final meters = haversineMeters(
        const LatLng(32.0, 35.0),
        const LatLng(33.0, 35.0),
      );
      expect(meters, closeTo(111195, 100));
    });

    test('the same point is 0 m', () {
      expect(haversineMeters(villageCenter, villageCenter), 0);
    });
  });

  group('selectRouteIssues', () {
    test('only open issues: received and planned', () {
      final selected = selectRouteIssues([
        issueAt('a', 32.71, 35.56),
        issueAt('b', 32.71, 35.56, status: IssueStatus.planned),
        issueAt('c', 32.71, 35.56, status: IssueStatus.fixed),
      ], now);
      expect(selected.map((i) => i.id), ['a', 'b']);
    });

    test('urgent first, then the highest score', () {
      final selected = selectRouteIssues([
        issueAt('low', 32.71, 35.56, severity: 1),
        issueAt('high', 32.71, 35.56, severity: 5),
        issueAt('urgentLow', 32.71, 35.56, severity: 1, urgent: true),
        issueAt('reporters', 32.71, 35.56, severity: 3, reporters: 10),
      ], now);
      // high: 50 + 2 = 52; reporters: 30 + 20 = 50; low: 10 + 2 = 12.
      expect(selected.map((i) => i.id), [
        'urgentLow',
        'high',
        'reporters',
        'low',
      ]);
    });

    test('waiting days count, up to 14', () {
      final selected = selectRouteIssues([
        issueAt('new', 32.71, 35.56, severity: 4), // 40 + 2 + 0 = 42
        issueAt('old', 32.71, 35.56, severity: 3, daysAgo: 30), // 30+2+14
      ], now);
      expect(selected.map((i) => i.id), ['old', 'new']); // 46 > 42
      expect(routeScore(selected.first, now), 46);
    });

    test('at most 15, the highest scores', () {
      final issues = [
        for (var s = 1; s <= 20; s++)
          issueAt('i$s', 32.71, 35.56, severity: 1 + s % 5, reporters: s),
      ];
      final selected = selectRouteIssues(issues, now);
      expect(selected, hasLength(maxRouteStops));
      final lowestIn = routeScore(selected.last, now);
      final out = issues.where((i) => !selected.contains(i));
      for (final issue in out) {
        expect(routeScore(issue, now), lessThanOrEqualTo(lowestIn));
      }
    });

    test('ties: the older issue first, then the id', () {
      final selected = selectRouteIssues([
        issueAt('b', 32.71, 35.56),
        issueAt('a', 32.71, 35.56),
        // One waiting day adds 1 point: 33 against 32.
        issueAt('older', 32.71, 35.56, daysAgo: 1),
      ], now);
      expect(selected.first.id, 'older');
      // a and b: same score, same age, so by id.
      expect(selected.skip(1).map((i) => i.id), ['a', 'b']);
    });
  });

  group('routeStart', () {
    test('the device location when it is in the village', () {
      const device = LatLng(32.715, 35.565);
      final start = routeStart(device);
      expect(start.point, device);
      expect(start.fromDepot, isFalse);
    });

    test('no location: the depot', () {
      final start = routeStart(null);
      expect(start.point, depot);
      expect(start.fromDepot, isTrue);
    });

    test('more than 20 km away (an emulator in California): the depot', () {
      final start = routeStart(const LatLng(37.422, -122.084));
      expect(start.point, depot);
      expect(start.fromDepot, isTrue);
      // 19 km north is still in range.
      expect(routeStart(const LatLng(32.88, 35.56)).fromDepot, isFalse);
    });
  });

  group('planRoute', () {
    test('no issues: no stops, 0 km, 0 minutes', () {
      final plan = planRoute(home, const []);
      expect(plan.stops, isEmpty);
      expect(plan.totalKm, 0);
      expect(plan.totalMinutes, 0);
    });

    test('points on a line are visited in order from the start', () {
      final plan = planRoute(home, [
        issueAt('far', 32.70, 35.58),
        issueAt('near', 32.70, 35.56),
        issueAt('middle', 32.70, 35.57),
      ]);
      expect(ids(plan), ['near', 'middle', 'far']);
      expect(plan.stops.map((s) => s.number), [1, 2, 3]);
    });

    test('km is air distance x 1.3; time is 25 km/h + 15 min a stop', () {
      final plan = planRoute(home, [issueAt('a', 32.71, 35.55)]);
      final airKm =
          haversineMeters(home.point, const LatLng(32.71, 35.55)) /
          1000; // about 1.11 km
      expect(plan.totalKm, closeTo(airKm * 1.3, 1e-9));
      expect(plan.totalMinutes, (airKm * 1.3 / 25 * 60 + 15).round());
      expect(plan.stops.single.legKm, closeTo(plan.totalKm, 1e-9));
      // The ETA of the first stop has no work time before it.
      expect(plan.stops.single.etaMinutes, (airKm * 1.3 / 25 * 60).round());
    });

    test('urgent issues are first even when they are far', () {
      final plan = planRoute(home, [
        issueAt('near', 32.70, 35.551),
        issueAt('farUrgent', 32.72, 35.58, urgent: true),
        issueAt('near2', 32.70, 35.552),
      ]);
      expect(ids(plan).first, 'farUrgent');
      expect(ids(plan).skip(1).toSet(), {'near', 'near2'});
    });

    test('the planned order is never longer than the given order', () {
      // Five scattered points: the planned route must not be longer than
      // simply driving them in the given order.
      const start = RouteStart(LatLng(32.700, 35.550), fromDepot: false);
      final issues = [
        issueAt('a', 32.700, 35.552),
        issueAt('b', 32.705, 35.553),
        issueAt('c', 32.700, 35.556),
        issueAt('d', 32.706, 35.558),
        issueAt('e', 32.701, 35.560),
      ];
      final plan = planRoute(start, issues);
      double length(List<Issue> order) {
        var total = 0.0;
        var here = start.point;
        for (final issue in order) {
          total += haversineMeters(here, issuePoint(issue));
          here = issuePoint(issue);
        }
        return total;
      }

      final ours = length([for (final s in plan.stops) s.issue]);
      final naive = length(issues);
      expect(ours, lessThanOrEqualTo(naive + 0.01));
      expect(plan.stops, hasLength(5));
    });

    test('2-opt improves a zig-zag to the best order', () {
      // Four points on a line, given in a zig-zag order; any route that
      // starts at the west end must visit them west to east.
      const start = RouteStart(LatLng(32.70, 35.540), fromDepot: false);
      final plan = planRoute(start, [
        issueAt('p4', 32.70, 35.580),
        issueAt('p1', 32.70, 35.550),
        issueAt('p3', 32.70, 35.570),
        issueAt('p2', 32.70, 35.560),
      ]);
      expect(ids(plan), ['p1', 'p2', 'p3', 'p4']);
    });

    test('the same input always gives the same route', () {
      final issues = [
        issueAt('a', 32.701, 35.556),
        issueAt('b', 32.712, 35.571),
        issueAt('c', 32.705, 35.564),
        issueAt('d', 32.718, 35.553),
      ];
      expect(ids(planRoute(home, issues)), ids(planRoute(home, issues)));
    });

    test('ETAs grow along the route', () {
      final plan = planRoute(home, [
        issueAt('a', 32.701, 35.556),
        issueAt('b', 32.712, 35.571),
        issueAt('c', 32.705, 35.564),
      ]);
      final etas = [for (final s in plan.stops) s.etaMinutes];
      expect(etas, orderedEquals([...etas]..sort()));
      expect(plan.totalMinutes, greaterThan(etas.last));
    });
  });
}
