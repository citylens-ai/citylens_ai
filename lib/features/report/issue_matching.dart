import 'package:latlong2/latlong.dart';

import '../../logic/geo.dart';
import '../../models/issue.dart';

// SF-9 (FR-9): which open issue a new report belongs to. Plain Dart without
// Firestore, so every rule is tested without a database.

/// A report up to this far from an open issue joins it, 30 m included.
const double mergeRadiusMeters = 30;

/// "Other" collects different problems, so it is never merged.
bool canMerge(IssueType type) => type != IssueType.other;

/// The issues that a report of [type] at [point] can join, best first: the
/// nearest, and at the same distance the oldest. [type] is the type the
/// resident confirmed, not the AI's suggestion.
List<Issue> matchingIssues(
  Iterable<Issue> issues, {
  required IssueType type,
  required LatLng point,
}) {
  if (!canMerge(type)) return const [];
  // Whole centimetres: two issues at the same distance must compare as
  // equal, also when the calculation differs far behind the decimal point.
  int distanceCm(Issue issue) =>
      (haversineMeters(LatLng(issue.lat, issue.lng), point) * 100).round();
  final matches = [
    for (final issue in issues)
      if (issue.type == type &&
          issue.status != IssueStatus.fixed &&
          distanceCm(issue) <= mergeRadiusMeters * 100)
        issue,
  ];
  return matches..sort((a, b) {
    final byDistance = distanceCm(a).compareTo(distanceCm(b));
    if (byDistance != 0) return byDistance;
    final byAge = a.createdAt.compareTo(b.createdAt);
    // Never "equal": every phone must choose the same issue.
    return byAge != 0 ? byAge : a.id.compareTo(b.id);
  });
}
