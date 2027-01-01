import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/data/firestore_issue_repository.dart';
import 'package:citylens_ai/data/firestore_mappers.dart';
import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/logic/priority.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/close_task/issue_closure.dart';
import 'package:citylens_ai/features/close_task/repair_check.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_report_repository.dart';

NewReport newReport(
  ReportIds ids, {
  int severity = 4,
  String description = 'פנס לא דולק',
  int jpegBytes = 1000,
  bool pending = false,
  double lat = 32.701,
}) => NewReport(
  ids: ids,
  userId: 'uid1',
  type: IssueType.brokenLight,
  severity: severity,
  lat: lat,
  lng: 35.304,
  description: description,
  descriptionHe: 'פנס רחוב שבור',
  descriptionAr: 'ar text',
  descriptionEn: 'Broken street light',
  classificationPending: pending,
  jpeg: Uint8List(jpegBytes),
);

void main() {
  group('priorityScore (PRD section 11)', () {
    test('matches the PRD examples', () {
      // Pothole, severity 5, 14 reporters, waiting 3 days: 73.
      expect(
        priorityScore(severity: 5, reportersCount: 14, waitingDays: 3),
        73,
      );
      // The same pothole near a school with rain tomorrow: 86.
      expect(
        priorityScore(
          severity: 5,
          reportersCount: 14,
          waitingDays: 3,
          nearSensitivePlace: true,
          rainTomorrow: true,
        ),
        86,
      );
    });

    test('caps reporters at 10 and waiting days at 14', () {
      expect(
        priorityScore(severity: 1, reportersCount: 50, waitingDays: 90),
        10 + 20 + 14,
      );
    });

    test('a new issue from one report scores 10 x severity + 2', () {
      for (var s = 1; s <= 5; s++) {
        expect(initialPriorityScore(s), 10 * s + 2);
      }
    });
  });

  group('buildReportDocuments', () {
    const ids = ReportIds(reportId: 'r', issueId: 'i', photoId: 'p');

    test('links the three documents and fills the new issue', () {
      final docs = buildReportDocuments(newReport(ids));
      expect(docs.issue.id, 'i');
      expect(docs.issue.status, IssueStatus.received);
      expect(docs.issue.reportersCount, 1);
      expect(docs.issue.isUrgent, isFalse);
      expect(docs.issue.photoId, 'p');
      expect(docs.issue.geohash, encodeGeohash(32.701, 35.304));
      expect(docs.issue.priorityScore, 42);
      expect(docs.report.issueId, 'i');
      expect(docs.report.photoId, 'p');
      expect(docs.report.userId, 'uid1');
      expect(docs.photo.issueId, 'i');
      expect(docs.photo.takenBy, 'uid1');
      expect(docs.photo.kind, PhotoKind.report);
    });

    test('rejects data the security rules would refuse', () {
      expect(
        () => buildReportDocuments(newReport(ids, severity: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildReportDocuments(newReport(ids, description: 'x' * 121)),
        throwsArgumentError,
      );
      expect(
        () => buildReportDocuments(newReport(ids, jpegBytes: Photo.maxBytes)),
        throwsArgumentError,
      );
      expect(
        () => buildReportDocuments(newReport(ids, jpegBytes: 0)),
        throwsArgumentError,
      );
    });
  });

  group('FirestoreReportRepository', () {
    late FakeFirebaseFirestore db;
    late FirestoreReportRepository repository;

    setUp(() {
      db = FakeFirebaseFirestore();
      repository = FirestoreReportRepository(db);
    });

    Future<int> count(String collection) async =>
        (await db.collection(collection).get()).size;

    test('writes photo, issue and report with the PRD fields', () async {
      final ids = repository.newIds();
      await repository.submit(newReport(ids, pending: true));

      final issue = (await db.collection('issues').doc(ids.issueId).get())
          .data()!;
      expect(issue['status'], 'received');
      expect(issue['type'], 'broken_light');
      expect(issue['photoId'], ids.photoId);
      expect(issue['priorityScore'], 42);
      expect(issue['classificationPending'], true);
      expect(issue['createdAt'], isA<Timestamp>());
      expect(issue.containsKey('place'), isFalse);

      final report = (await db.collection('reports').doc(ids.reportId).get())
          .data()!;
      expect(
        report.keys,
        unorderedEquals([
          'userId',
          'issueId',
          'photoId',
          'type',
          'description',
          'createdAt',
          'lat',
          'lng',
        ]),
      );
      expect(report['issueId'], ids.issueId);

      final photo = (await db.collection('photos').doc(ids.photoId).get())
          .data()!;
      expect(photo['jpeg'], isA<Blob>());
      expect(photo['kind'], 'report');
      expect(photo['takenBy'], 'uid1');
    });

    test('double submit with the same ids saves one report', () async {
      final ids = repository.newIds();
      final report = newReport(ids);
      // Two taps at the same time, then a late retry.
      await Future.wait([repository.submit(report), repository.submit(report)]);
      await repository.submit(report);
      expect(await count('reports'), 1);
      expect(await count('issues'), 1);
      expect(await count('photos'), 1);
    });

    test('new ids are different for every draft', () {
      final a = repository.newIds();
      final b = repository.newIds();
      expect(a.reportId, isNot(b.reportId));
      expect(a.issueId, isNot(b.issueId));
      expect(a.photoId, isNot(b.photoId));
    });

    test('invalid data writes nothing', () async {
      final ids = repository.newIds();
      await expectLater(
        repository.submit(newReport(ids, severity: 6)),
        throwsArgumentError,
      );
      expect(await count('reports'), 0);
      expect(await count('issues'), 0);
      expect(await count('photos'), 0);
    });

    test('watchMyReports: only my reports, newest first (S-7)', () async {
      Future<void> add(String id, String userId, DateTime createdAt) =>
          db.collection('reports').doc(id).set({
            'userId': userId,
            'issueId': 'issue-$id',
            'photoId': 'photo-$id',
            'type': 'waste',
            'description': '',
            'createdAt': Timestamp.fromDate(createdAt),
          });
      await add('old', 'uid1', DateTime(2026, 12, 1));
      await add('new', 'uid1', DateTime(2026, 12, 12));
      await add('theirs', 'uid2', DateTime(2026, 12, 13));
      // A broken document is skipped, not an error for the whole list.
      await db.collection('reports').doc('broken').set({'userId': 'uid1'});

      final mine = await repository.watchMyReports('uid1').first;
      expect(mine.map((r) => r.id), ['new', 'old']);
      expect(mine.first.type, IssueType.waste);
      expect(mine.first.waitingToSend, isFalse);
    });
  });

  group('FirestoreIssueRepository', () {
    test('getIssue and watchIssue read the stored issue', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final ids = reports.newIds();

      expect(await issues.getIssue(ids.issueId), isNull);
      await reports.submit(newReport(ids));

      final issue = await issues.getIssue(ids.issueId);
      expect(issue!.type, IssueType.brokenLight);
      expect(issue.severity, 4);
      expect(issue.descriptionFor('en'), 'Broken street light');

      final watched = issues.watchIssue(ids.issueId);
      expect((await watched.first)!.status, IssueStatus.received);

      await db.collection(Collections.issues).doc(ids.issueId).update({
        'status': 'planned',
      });
      expect((await issues.getIssue(ids.issueId))!.status, IssueStatus.planned);
    });

    test('watchOpenIssues: received and planned only (SF-4)', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final received = reports.newIds();
      final planned = reports.newIds();
      final fixed = reports.newIds();
      // Far apart, so that they stay three issues (SF-9).
      for (final (n, ids) in [received, planned, fixed].indexed) {
        await reports.submit(newReport(ids, lat: 32.70 + n * 0.01));
      }
      final col = db.collection(Collections.issues);
      await col.doc(planned.issueId).update({'status': 'planned'});
      await col.doc(fixed.issueId).update({'status': 'fixed'});

      final open = await issues.watchOpenIssues().first;
      expect(open.map((i) => i.id).toSet(), {
        received.issueId,
        planned.issueId,
      });
    });

    test('getPhoto reads the report photo, null when missing', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final ids = reports.newIds();
      await reports.submit(newReport(ids, jpegBytes: 1234));

      final photo = await issues.getPhoto(ids.photoId);
      expect(photo!.kind, PhotoKind.report);
      expect(photo.issueId, ids.issueId);
      expect(photo.jpeg.length, 1234);
      expect(await issues.getPhoto('missing'), isNull);
    });

    test('the answer of the AI is in the closure, never in the issue '
        '(SF-24)', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final ids = reports.newIds();
      await reports.submit(newReport(ids));
      await issues.closeIssue(
        issueId: ids.issueId,
        closedBy: 'crew1',
        afterPhotoId: issues.afterPhotoId(ids.issueId),
        jpeg: Uint8List(5),
        check: const RepairCheck(
          result: RepairResult.notFixed,
          confidence: 0.8,
          reason: CloseReason.temporary,
        ),
      );
      final check = await issues.getRepairCheck(ids.issueId);
      expect(check!.result, RepairResult.notFixed);
      expect(check.confidence, 0.8);
      expect(check.reason, CloseReason.temporary);
      final raw =
          (await db.collection(Collections.issues).doc(ids.issueId).get())
              .data()!;
      expect(raw['verificationResult'], VerificationResults.notVerified);
      expect(raw.keys, isNot(contains('closeReason')));
      expect(raw.keys, isNot(contains('verificationConfidence')));
      expect(await issues.getRepairCheck('missing'), isNull);
    });

    test('closeIssue writes the after photo, the issue and the closure '
        '(SF-5, FR-21)', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final ids = reports.newIds();
      await reports.submit(newReport(ids));
      final afterId = issues.afterPhotoId(ids.issueId);
      expect(afterId, isNot(ids.photoId));

      await issues.closeIssue(
        issueId: ids.issueId,
        closedBy: 'crew1',
        afterPhotoId: afterId,
        jpeg: Uint8List(500),
      );

      final photo = await issues.getPhoto(afterId);
      expect(photo!.kind, PhotoKind.after);
      expect(photo.issueId, ids.issueId);
      expect(photo.takenBy, 'crew1');
      expect(photo.jpeg.length, 500);

      final issue = await issues.getIssue(ids.issueId);
      expect(issue!.status, IssueStatus.fixed);
      expect(issue.closedAt, isNotNull);
      expect(issue.verificationResult, VerificationResults.notVerified);
      // The original report photo stays on the issue.
      expect(issue.photoId, ids.photoId);

      final closure = await db
          .collection(Collections.issueClosures)
          .doc(ids.issueId)
          .get();
      final parsed = issueClosureFromFirestore(closure.id, closure.data()!);
      expect(parsed.issueId, ids.issueId);
      expect(parsed.closedBy, 'crew1');
      expect(await issues.getRepairCheck(ids.issueId), isNull);
      // No personal data on the issue document itself (FR-33).
      final raw =
          (await db.collection(Collections.issues).doc(ids.issueId).get())
              .data()!;
      expect(raw.containsKey('closedBy'), isFalse);
    });

    test('watchIssues lists every issue and follows changes; setUrgent '
        'changes only isUrgent (SF-6, FR-24, FR-25)', () async {
      final db = FakeFirebaseFirestore();
      final reports = FirestoreReportRepository(db);
      final issues = FirestoreIssueRepository(db);
      final first = reports.newIds();
      final second = reports.newIds();
      await reports.submit(newReport(first));
      await reports.submit(newReport(second, severity: 2, lat: 32.72));

      final all = await issues.watchIssues().first;
      expect([
        for (final i in all) i.id,
      ], unorderedEquals([first.issueId, second.issueId]));
      expect(all.every((i) => !i.isUrgent), isTrue);

      final before =
          (await db.collection(Collections.issues).doc(second.issueId).get())
              .data()!;
      await issues.setUrgent(second.issueId, urgent: true);
      final after =
          (await db.collection(Collections.issues).doc(second.issueId).get())
              .data()!;
      expect(after['isUrgent'], isTrue);
      // Nothing else changed (the rules allow only this field).
      expect({...after}..remove('isUrgent'), {...before}..remove('isUrgent'));

      final next = await issues.watchIssues().first;
      expect(next.singleWhere((i) => i.id == second.issueId).isUrgent, isTrue);

      await issues.setUrgent(second.issueId, urgent: false);
      expect((await issues.getIssue(second.issueId))!.isUrgent, isFalse);
    });

    test(
      'setPlanned changes only the status, both ways (SF-17, FR-68)',
      () async {
        final db = FakeFirebaseFirestore();
        final reports = FirestoreReportRepository(db);
        final issues = FirestoreIssueRepository(db);
        final ids = reports.newIds();
        await reports.submit(newReport(ids));
        Future<Map<String, dynamic>> stored() async =>
            (await db.collection(Collections.issues).doc(ids.issueId).get())
                .data()!;

        final before = await stored();
        await issues.setPlanned(ids.issueId, planned: true);
        expect(await stored(), {...before, 'status': 'planned'});
        await issues.setPlanned(ids.issueId, planned: false);
        expect(await stored(), before);
      },
    );
  });

  group('FakeReportRepository', () {
    test('two taps while the first send is running save one report', () async {
      final repository = FakeReportRepository()..holdWrites = Completer();
      final report = newReport(repository.newIds());
      final first = repository.submit(report);
      final second = repository.submit(report);
      repository.holdWrites!.complete();
      await Future.wait([first, second]);
      expect(repository.submitCalls, 2);
      expect(repository.writes, 1);
      expect(repository.issues.issues, hasLength(1));
    });

    test('a failed send can be retried', () async {
      final repository = FakeReportRepository()
        ..failNextWrite = StateError('offline');
      final report = newReport(repository.newIds());
      await expectLater(repository.submit(report), throwsStateError);
      await repository.submit(report);
      expect(repository.writes, 1);
    });
  });
}
