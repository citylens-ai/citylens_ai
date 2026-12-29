import 'dart:typed_data';

import 'package:citylens_ai/data/firestore_mappers.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Local time: Timestamp.toDate() returns local time, and DateTime ==
  // also compares the time zone flag.
  final createdAt = DateTime(2026, 12, 10, 8, 30);

  Issue newIssue({String? descriptionEn = 'Broken street light'}) => Issue(
    id: 'issue1',
    type: IssueType.brokenLight,
    severity: 4,
    status: IssueStatus.received,
    lat: 32.7,
    lng: 35.3,
    geohash: 'sv8wrqfm0',
    priorityScore: 42,
    reportersCount: 1,
    createdAt: createdAt,
    descriptionHe: 'פנס רחוב שבור',
    descriptionAr: 'ar text',
    descriptionEn: descriptionEn,
    photoId: 'photo1',
    place: 'רחוב ראשי',
  );

  group('stored codes (PRD section 11)', () {
    test('issue types use the PRD snake_case codes', () {
      expect(IssueType.values.map((t) => t.code), [
        'pothole',
        'broken_light',
        'waste',
        'broken_sidewalk',
        'other',
      ]);
    });

    test('fromCode reads every code back and rejects unknown ones', () {
      for (final type in IssueType.values) {
        expect(IssueType.fromCode(type.code), type);
      }
      for (final status in IssueStatus.values) {
        expect(IssueStatus.fromCode(status.code), status);
      }
      for (final kind in PhotoKind.values) {
        expect(PhotoKind.fromCode(kind.code), kind);
      }
      expect(IssueType.fromCode('brokenLight'), isNull);
      expect(IssueStatus.fromCode(null), isNull);
    });
  });

  group('Issue', () {
    test('waitingDays is computed from createdAt, never negative', () {
      final issue = newIssue();
      expect(issue.waitingDaysOn(createdAt), 0);
      expect(issue.waitingDaysOn(createdAt.add(const Duration(hours: 47))), 1);
      expect(issue.waitingDaysOn(createdAt.add(const Duration(days: 3))), 3);
      expect(
        issue.waitingDaysOn(createdAt.subtract(const Duration(days: 1))),
        0,
      );
    });

    test('English description falls back to Hebrew', () {
      expect(newIssue().descriptionFor('en'), 'Broken street light');
      expect(
        newIssue(descriptionEn: null).descriptionFor('en'),
        'פנס רחוב שבור',
      );
      expect(newIssue().descriptionFor('ar'), 'ar text');
    });

    test('Firestore map has the PRD fields and no display-only field', () {
      final map = issueToFirestore(newIssue());
      expect(map['type'], 'broken_light');
      expect(map['status'], 'received');
      expect(map['createdAt'], Timestamp.fromDate(createdAt));
      expect(map['nearSensitivePlace'], 0);
      expect(map['rainTomorrow'], 0);
      expect(map['classificationPending'], false);
      expect(map.containsKey('place'), isFalse);
      expect(map.containsKey('id'), isFalse);
      expect(map.containsKey('waitingDays'), isFalse);
      // Optional fields that are null are not written at all.
      expect(map.containsKey('closedAt'), isFalse);
      expect(map.containsKey('escalationReason'), isFalse);
    });

    test('round trip keeps every stored field', () {
      final original = newIssue();
      final copy = issueFromFirestore('issue1', issueToFirestore(original));
      expect(copy.id, 'issue1');
      expect(copy.type, original.type);
      expect(copy.severity, original.severity);
      expect(copy.status, original.status);
      expect(copy.lat, original.lat);
      expect(copy.lng, original.lng);
      expect(copy.geohash, original.geohash);
      expect(copy.priorityScore, original.priorityScore);
      expect(copy.reportersCount, original.reportersCount);
      expect(copy.isUrgent, isFalse);
      expect(copy.createdAt, original.createdAt);
      expect(copy.descriptionHe, original.descriptionHe);
      expect(copy.descriptionAr, original.descriptionAr);
      expect(copy.descriptionEn, original.descriptionEn);
      expect(copy.photoId, original.photoId);
      expect(copy.classificationPending, isFalse);
      expect(copy.place, isNull, reason: 'place is display only');
    });

    test('reads 0/1 boosts and whole-number coordinates', () {
      final map = issueToFirestore(newIssue())
        ..['nearSensitivePlace'] = 1
        ..['lat'] = 33;
      final issue = issueFromFirestore('issue1', map);
      expect(issue.nearSensitivePlace, isTrue);
      expect(issue.rainTomorrow, isFalse);
      expect(issue.lat, 33.0);
    });

    test('missing or unknown values throw a clear FormatException', () {
      final noType = issueToFirestore(newIssue())..remove('type');
      expect(
        () => issueFromFirestore('issue1', noType),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('issues/issue1: field "type"'),
          ),
        ),
      );
      final badStatus = issueToFirestore(newIssue())..['status'] = 'done';
      expect(
        () => issueFromFirestore('issue1', badStatus),
        throwsFormatException,
      );
    });
  });

  group('Report', () {
    final report = Report(
      id: 'report1',
      userId: 'uid1',
      issueId: 'issue1',
      photoId: 'photo1',
      type: IssueType.pothole,
      description: 'בור ליד הגן',
      createdAt: createdAt,
      status: IssueStatus.planned,
    );

    test('status is not stored; it comes from the issue', () {
      final map = reportToFirestore(report);
      expect(
        map.keys,
        unorderedEquals([
          'userId',
          'issueId',
          'photoId',
          'type',
          'description',
          'createdAt',
        ]),
      );
      final copy = reportFromFirestore(
        'report1',
        map,
        status: IssueStatus.fixed,
      );
      expect(copy.status, IssueStatus.fixed);
      expect(copy.isEditable, isFalse);
      expect(copy.type, IssueType.pothole);
      expect(copy.photoId, 'photo1');
      expect(copy.createdAt, createdAt);
    });

    test('copyWith changes only type and description', () {
      final edited = report.copyWith(type: IssueType.waste, description: 'x');
      expect(edited.type, IssueType.waste);
      expect(edited.description, 'x');
      expect(edited.issueId, report.issueId);
      expect(edited.photoId, report.photoId);
      expect(edited.userId, report.userId);
    });
  });

  group('Photo', () {
    test('jpeg is stored as Firestore Bytes and read back', () {
      final photo = Photo(
        id: 'photo1',
        issueId: 'issue1',
        takenBy: 'uid1',
        kind: PhotoKind.report,
        takenAt: createdAt,
        jpeg: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
      );
      final map = photoToFirestore(photo);
      expect(map['jpeg'], isA<Blob>());
      expect(map['kind'], 'report');
      final copy = photoFromFirestore('photo1', map);
      expect(copy.jpeg, photo.jpeg);
      expect(copy.kind, PhotoKind.report);
      expect(copy.takenBy, 'uid1');
    });

    test('size limits follow PRD section 11', () {
      expect(Photo.maxLongSide, 1280);
      expect(Photo.targetBytes, 300 * 1024);
      expect(Photo.maxBytes, lessThan(1024 * 1024));
    });
  });
}
