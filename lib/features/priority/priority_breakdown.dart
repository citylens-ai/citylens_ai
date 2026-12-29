// The parts of an issue's priority score, for the route order (FR-13) and
// for the explanation line (FR-41). PRD section 11, "חישוב ציון העדיפות".
//
// Pure Dart: the clock and the boosts are parameters, so it is easy to test.
// In Sprint 01 the boosts are computed on the device and never read from
// the stored issue fields (they stay 0 in Firestore).

import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../../models/issue.dart';
import 'sensitive_place.dart';
import '../../logic/geo.dart';
import '../../logic/priority.dart';

/// Reporters above this count add nothing more.
const int maxScoredReporters = 10;

/// Waiting days above this add nothing more.
const int maxScoredWaitingDays = 14;

/// A sensitive place this close (or closer) gives the boost (FR-39).
const double sensitivePlaceRadiusMeters = 50;

/// The closest sensitive place within [sensitivePlaceRadiusMeters].
class NearPlace {
  const NearPlace(this.type, this.meters);

  final SensitivePlaceType type;

  /// Air distance, rounded to whole metres for display.
  final int meters;
}

/// Every part of the score, with its points.
class PriorityBreakdown {
  const PriorityBreakdown({
    required this.severity,
    required this.reportersCount,
    required this.waitingDays,
    this.isUrgent = false,
    this.nearPlace,
    this.rainTomorrow = false,
  });

  final int severity;

  /// The real count (shown); only up to [maxScoredReporters] count.
  final int reportersCount;

  /// The real days (shown); only up to [maxScoredWaitingDays] count.
  final int waitingDays;

  /// Urgent issues come first no matter the score (SF-6).
  final bool isUrgent;

  /// Null when no sensitive place is near, or none are loaded.
  final NearPlace? nearPlace;
  final bool rainTomorrow;

  int get severityPoints => 10 * severity;
  int get reporterPoints => 2 * min(reportersCount, maxScoredReporters);
  int get waitingPoints => min(waitingDays, maxScoredWaitingDays);
  int get placePoints => nearPlace == null ? 0 : 8;
  int get rainPoints => rainTomorrow ? 5 : 0;

  /// The same formula as [priorityScore], so the two never disagree.
  int get total => priorityScore(
    severity: severity,
    reportersCount: reportersCount,
    waitingDays: waitingDays,
    nearSensitivePlace: nearPlace != null,
    rainTomorrow: rainTomorrow,
  );
}

/// The breakdown of [issue] on [now], with the boosts the device knows.
PriorityBreakdown priorityBreakdown(
  Issue issue,
  DateTime now, {
  NearPlace? nearPlace,
  bool rainTomorrow = false,
}) => PriorityBreakdown(
  severity: issue.severity,
  reportersCount: issue.reportersCount,
  waitingDays: issue.waitingDaysOn(now),
  isUrgent: issue.isUrgent,
  nearPlace: nearPlace,
  rainTomorrow: rainTomorrow,
);

/// The closest of [places] to ([lat], [lng]) when it is at most
/// [sensitivePlaceRadiusMeters] away (exactly 50 m counts, FR-39), else null.
NearPlace? nearPlaceOf(
  double lat,
  double lng,
  Iterable<SensitivePlace> places,
) {
  final here = LatLng(lat, lng);
  SensitivePlace? best;
  var bestMeters = double.infinity;
  for (final place in places) {
    final meters = haversineMeters(here, LatLng(place.lat, place.lng));
    if (meters < bestMeters) {
      best = place;
      bestMeters = meters;
    }
  }
  if (best == null || bestMeters > sensitivePlaceRadiusMeters) return null;
  return NearPlace(best.type, bestMeters.round());
}

/// What the device knows beyond the issue itself (FR-39, FR-40). Computed
/// on the device in Sprint 01, never written to Firestore.
class PriorityBoosts {
  const PriorityBoosts({this.places = const [], this.rainTomorrow = false});

  /// No boosts: nothing loaded yet, or the services failed (NFR-21).
  static const none = PriorityBoosts();

  /// The sensitive places of the village; empty when not loaded.
  final List<SensitivePlace> places;

  /// The forecast says 2 mm or more in the next 24 hours (FR-40).
  final bool rainTomorrow;

  /// Rain makes potholes worse; other types get no rain boost (FR-40).
  bool rainBoostFor(Issue issue) =>
      rainTomorrow && issue.type == IssueType.pothole;

  /// The breakdown of [issue] on [now] with these boosts.
  PriorityBreakdown breakdown(Issue issue, DateTime now) => priorityBreakdown(
    issue,
    now,
    nearPlace: nearPlaceOf(issue.lat, issue.lng, places),
    rainTomorrow: rainBoostFor(issue),
  );
}
