import 'dart:typed_data';

import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/location/village.dart';
import 'package:citylens_ai/logic/priority.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:image/image.dart' as img;
import 'package:latlong2/latlong.dart';

// The test data of the local emulator. Everything here is made up: no real
// people, photos or passwords. Field names are the ones in
// lib/data/firestore_mappers.dart (test/emulator_test.dart reads every
// document through those mappers).

/// For all seeded accounts. Works only in the local emulator.
const String seedPassword = 'emulator-only';

typedef SeedUser = ({String uid, String email, String role});

const SeedUser seedResident = (
  uid: 'seed-resident',
  email: 'resident@example.com',
  role: 'resident',
);

/// Has no reports: can join an issue of [seedResident] (SF-9).
const SeedUser seedResident2 = (
  uid: 'seed-resident-2',
  email: 'resident2@example.com',
  role: 'resident',
);
const SeedUser seedCrew = (
  uid: 'seed-crew',
  email: 'crew@example.com',
  role: 'crew',
);
const SeedUser seedManager = (
  uid: 'seed-manager',
  email: 'manager@example.com',
  role: 'manager',
);
const List<SeedUser> seedUsers = [
  seedResident,
  seedResident2,
  seedCrew,
  seedManager,
];

class SeedIssue {
  const SeedIssue(
    this.id,
    this.type, {
    required this.severity,
    required this.north,
    required this.east,
    required this.note,
    this.status = IssueStatus.received,
    this.daysAgo = 1,
    this.isUrgent = false,
  });

  final String id;
  final IssueType type;
  final int severity;

  /// Metres from the village centre.
  final double north;
  final double east;
  final String note;
  final IssueStatus status;
  final int daysAgo;
  final bool isUrgent;

  LatLng get position => offsetFromCenter(north: north, east: east);
}

/// FR-9 merges a new report into an OPEN issue of the SAME type up to 30 m
/// away (SF-9). These stay separate issues: they were not sent by the app.
/// Like Sprint 01 issues they have no reporter records. Distances are from
/// `seed-dup-base`.
const List<SeedIssue> seedIssues = [
  SeedIssue(
    'seed-dup-base',
    IssueType.pothole,
    severity: 3,
    north: 0,
    east: 0,
    daysAgo: 5,
    note: 'FR-9 base pothole',
  ),
  SeedIssue(
    'seed-dup-near',
    IssueType.pothole,
    severity: 3,
    north: 12,
    east: 0,
    daysAgo: 3,
    note: 'FR-9 duplicate, 12 m from base',
  ),
  SeedIssue(
    'seed-dup-inside',
    IssueType.pothole,
    severity: 4,
    north: 29.5,
    east: 0,
    daysAgo: 2,
    note: 'FR-9 duplicate, 29.5 m: just inside',
  ),
  SeedIssue(
    'seed-dup-outside',
    IssueType.pothole,
    severity: 3,
    north: -30.5,
    east: 0,
    daysAgo: 2,
    note: 'FR-9 not a duplicate, 30.5 m: just outside',
  ),
  SeedIssue(
    'seed-dup-other-type',
    IssueType.waste,
    severity: 2,
    north: 0,
    east: 8,
    note: 'FR-9 not a duplicate: other type, 8 m',
  ),
  SeedIssue(
    'seed-dup-fixed',
    IssueType.pothole,
    severity: 3,
    north: 0,
    east: -6,
    status: IssueStatus.fixed,
    daysAgo: 9,
    note: 'FR-9 not a duplicate: already fixed, 6 m',
  ),
  SeedIssue(
    'seed-light',
    IssueType.brokenLight,
    severity: 4,
    north: 400,
    east: 250,
    status: IssueStatus.planned,
    daysAgo: 6,
    note: 'Broken street light',
  ),
  SeedIssue(
    'seed-sidewalk',
    IssueType.brokenSidewalk,
    severity: 5,
    north: -350,
    east: 300,
    isUrgent: true,
    note: 'Broken sidewalk, marked urgent',
  ),
];

/// One document: its path and its fields in plain Dart types.
typedef SeedDocument = ({String path, Map<String, Object?> data});

/// All Firestore documents. [now] is a parameter so tests are repeatable.
List<SeedDocument> buildSeedDocuments(DateTime now) {
  final jpeg = _testPhoto();
  return [
    for (final user in seedUsers)
      (
        path: 'users/${user.uid}',
        data: {
          'email': user.email,
          'role': user.role,
          'createdAt': now.subtract(const Duration(days: 30)),
          'language': 'he',
        },
      ),
    for (final issue in seedIssues) ..._issueDocuments(issue, now, jpeg),
  ];
}

List<SeedDocument> _issueDocuments(
  SeedIssue issue,
  DateTime now,
  Uint8List jpeg,
) {
  final createdAt = now.subtract(Duration(days: issue.daysAgo));
  final closedAt = createdAt.add(const Duration(days: 1));
  final isFixed = issue.status == IssueStatus.fixed;
  final photoId = '${issue.id}-photo';
  final position = issue.position;
  final description = '[SEED] ${issue.note}';
  return [
    (
      path: 'issues/${issue.id}',
      data: {
        'type': issue.type.code,
        'severity': issue.severity,
        'status': issue.status.code,
        'lat': position.latitude,
        'lng': position.longitude,
        'geohash': encodeGeohash(position.latitude, position.longitude),
        'priorityScore': initialPriorityScore(issue.severity),
        'reportersCount': 1,
        'isUrgent': issue.isUrgent,
        'createdAt': createdAt,
        // English in every language: seed data is for developers.
        'descriptionHe': description,
        'descriptionAr': description,
        'descriptionEn': description,
        'photoId': photoId,
        'classificationPending': false,
        'nearSensitivePlace': 0,
        'rainTomorrow': 0,
        if (isFixed) 'closedAt': closedAt,
        if (isFixed) 'verificationResult': 'not_verified',
      },
    ),
    (
      path: 'reports/${issue.id}-report',
      data: {
        'userId': seedResident.uid,
        'issueId': issue.id,
        'photoId': photoId,
        'type': issue.type.code,
        'description': description,
        'createdAt': createdAt,
      },
    ),
    (
      path: 'photos/$photoId',
      data: _photo(issue.id, seedResident.uid, 'report', createdAt, jpeg),
    ),
    if (isFixed) ...[
      (
        path: 'issueClosures/${issue.id}',
        data: {
          'issueId': issue.id,
          'closedBy': seedCrew.uid,
          'closedAt': closedAt,
        },
      ),
      (
        path: 'photos/${issue.id}-after',
        data: _photo(issue.id, seedCrew.uid, 'after', closedAt, jpeg),
      ),
    ],
  ];
}

Map<String, Object?> _photo(
  String issueId,
  String takenBy,
  String kind,
  DateTime takenAt,
  Uint8List jpeg,
) => {
  'issueId': issueId,
  'takenBy': takenBy,
  'kind': kind,
  'takenAt': takenAt,
  'jpeg': jpeg,
};

/// A point [north] and [east] metres from the village centre.
LatLng offsetFromCenter({required double north, required double east}) {
  const distance = Distance(calculator: Haversine());
  final moved = distance.offset(
    villageCenter,
    north.abs(),
    north < 0 ? 180 : 0,
  );
  return distance.offset(moved, east.abs(), east < 0 ? -90 : 90);
}

/// A drawn picture, not a real photo.
Uint8List _testPhoto() {
  final image = img.Image(width: 640, height: 480);
  img.fill(image, color: img.ColorRgb8(120, 130, 140));
  img.fillCircle(
    image,
    x: 320,
    y: 280,
    radius: 90,
    color: img.ColorRgb8(50, 50, 55),
  );
  img.drawString(
    image,
    'EMULATOR TEST PHOTO',
    font: img.arial24,
    x: 180,
    y: 60,
  );
  return img.encodeJpg(image, quality: 80);
}
