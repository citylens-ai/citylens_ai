import 'dart:math';

import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/features/report/issue_matching.dart';
import 'package:citylens_ai/logic/geo.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

const here = LatLng(32.71, 35.56);

LatLng move(LatLng from, {double north = 0, double east = 0}) {
  const metersPerDegree = 6371000 * pi / 180;
  return LatLng(
    from.latitude + north / metersPerDegree,
    from.longitude + east / (metersPerDegree * cos(from.latitude * pi / 180)),
  );
}

Issue issue(
  String id, {
  double north = 0,
  double east = 0,
  IssueType type = IssueType.pothole,
  IssueStatus status = IssueStatus.received,
  int day = 1,
}) {
  final at = move(here, north: north, east: east);
  return Issue(
    id: id,
    type: type,
    severity: 3,
    status: status,
    lat: at.latitude,
    lng: at.longitude,
    geohash: encodeGeohash(at.latitude, at.longitude),
    priorityScore: 32,
    reportersCount: 1,
    createdAt: DateTime.utc(2026, 12, day),
    descriptionHe: '',
    descriptionAr: '',
  );
}

void main() {
  List<String> match(
    List<Issue> issues, {
    IssueType type = IssueType.pothole,
  }) => [
    for (final issue in matchingIssues(issues, type: type, point: here))
      issue.id,
  ];

  group('matchingIssues', () {
    test('29.5 m and 30 m match, 30.5 m does not', () {
      expect(match([issue('a', north: 29.5)]), ['a']);
      expect(match([issue('a', north: 30)]), ['a']);
      expect(match([issue('a', east: -30)]), ['a']);
      expect(match([issue('a', north: 30.5)]), isEmpty);
      expect(match([issue('a', east: 30.5)]), isEmpty);
    });

    test('received and planned match, fixed does not', () {
      expect(
        match([
          issue('received', north: 1),
          issue('planned', north: 2, status: IssueStatus.planned),
          issue('fixed', status: IssueStatus.fixed),
        ]),
        ['received', 'planned'],
      );
    });

    test('only the same type', () {
      final issues = [issue('a'), issue('b', type: IssueType.waste)];
      expect(match(issues, type: IssueType.waste), ['b']);
      expect(match(issues, type: IssueType.brokenLight), isEmpty);
    });

    test('"other" never matches, not even "other"', () {
      expect(canMerge(IssueType.other), isFalse);
      expect(
        match([issue('a', type: IssueType.other)], type: IssueType.other),
        isEmpty,
      );
    });

    test('the nearest first, also when it is newer', () {
      expect(
        match([
          issue('far', north: 20, day: 1),
          issue('near', north: 10, day: 9),
        ]),
        ['near', 'far'],
      );
    });

    test('at the same distance the oldest first', () {
      expect(
        match([
          issue('new', north: 20, day: 5),
          issue('old', north: -20, day: 2),
          issue('middle', east: 20, day: 3),
        ]),
        ['old', 'middle', 'new'],
      );
    });

    test('same distance and time: the same order on every phone', () {
      final issues = [issue('b'), issue('a')];
      expect(match(issues), ['a', 'b']);
      expect(match(issues.reversed.toList()), ['a', 'b']);
    });
  });

  group('merge cells', () {
    test('nine different cells, the own cell first', () {
      final cells = mergeCellsAround(here.latitude, here.longitude);
      expect(cells, hasLength(9));
      expect(
        cells.first,
        encodeGeohash(here.latitude, here.longitude, precision: 7),
      );
    });

    test('at the edge of the map there is still a valid cell', () {
      expect(mergeCellsAround(0, 180), hasLength(9));
      expect(mergeCellsAround(0, 179.9999), hasLength(9));
    });

    test('any point up to 30 m away is covered from both sides', () {
      final random = Random(9);
      for (var i = 0; i < 5000; i++) {
        final a = LatLng(
          29.5 + random.nextDouble() * 4,
          34.2 + random.nextDouble() * 1.7,
        );
        final angle = random.nextDouble() * 2 * pi;
        final b = move(a, north: 30 * cos(angle), east: 30 * sin(angle));
        expect(haversineMeters(a, b), closeTo(30, 0.01));

        final cellOfA = encodeGeohash(a.latitude, a.longitude, precision: 7);
        final cellOfB = encodeGeohash(b.latitude, b.longitude, precision: 7);
        // The guards: each report reads the guard the other one writes.
        expect(mergeCellsAround(a.latitude, a.longitude), contains(cellOfB));
        expect(mergeCellsAround(b.latitude, b.longitude), contains(cellOfA));
        // The query of a finds an issue at b.
        final within = mergeCellsWithin(a.latitude, a.longitude, 30);
        expect(within, contains(cellOfB));
        expect(within.length, lessThanOrEqualTo(4));
      }
    });
  });
}
