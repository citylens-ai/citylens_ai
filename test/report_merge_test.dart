// SF-9 (FR-9, FR-10): how the repository joins a report to an open issue.
// The races and the late transaction need the real SDK and the security
// rules: integration_test/merge_race_test.dart.

import 'dart:typed_data';

import 'package:citylens_ai/data/firestore_mappers.dart';
import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const lat = 32.71, lng = 35.56;

/// One metre in degrees of latitude.
const metre = 1 / 111194.93;

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreReportRepository repository;

  setUp(() {
    db = FakeFirebaseFirestore();
    repository = FirestoreReportRepository(db);
  });

  NewReport report(
    String userId, {
    IssueType type = IssueType.pothole,
    double north = 0,
    int severity = 3,
  }) => NewReport(
    ids: repository.newIds(),
    userId: userId,
    type: type,
    severity: severity,
    lat: lat + north * metre,
    lng: lng,
    description: 'text of $userId',
    descriptionHe: 'he',
    descriptionAr: 'ar',
    classificationPending: false,
    jpeg: Uint8List(100),
  );

  Future<Map<String, dynamic>?> read(String path) async =>
      (await db.doc(path).get()).data();
  Future<int> count(String collection) async =>
      (await db.collection(collection).get()).size;

  test('a new issue: count 1, reporter record and guard', () async {
    final first = report('a');
    final result = await repository.submit(first);
    expect(result.outcome, SubmitOutcome.newIssue);

    final issueId = first.ids.issueId;
    expect((await read('issues/$issueId'))!['reportersCount'], 1);
    expect(
      (await read('issues/$issueId/reporters/a'))!['reportId'],
      first.ids.reportId,
    );
    final cell = encodeGeohash(lat, lng, precision: 7);
    expect((await read('mergeGuards/pothole_$cell'))!['issueId'], issueId);
    expect(
      (await read('photos/${first.ids.photoId}'))!['reportId'],
      first.ids.reportId,
    );
    expect((await read('reports/${first.ids.reportId}'))!['lat'], lat);
  });

  test('another resident joins: count 2, the issue stays as it was', () async {
    final first = report('a');
    await repository.submit(first);
    final before = (await read('issues/${first.ids.issueId}'))!;

    final second = report('b', north: 29.5, severity: 5);
    final result = await repository.submit(second);
    expect(result.outcome, SubmitOutcome.joined);
    expect(result.reportersCount, 2);
    expect(result.status, IssueStatus.received);

    expect(await count('issues'), 1);
    expect(await read('issues/${first.ids.issueId}'), {
      ...before,
      'reportersCount': 2,
    });
    final saved = (await read('reports/${second.ids.reportId}'))!;
    expect(saved['issueId'], first.ids.issueId);
    expect(saved['photoId'], second.ids.photoId);
    expect(saved['lat'], second.lat);
    final photo = (await read('photos/${second.ids.photoId}'))!;
    expect(photo['issueId'], first.ids.issueId);
    expect(photo['reportId'], second.ids.reportId);
  });

  test('30.5 m away opens a new issue', () async {
    await repository.submit(report('a'));
    final result = await repository.submit(report('b', north: 30.5));
    expect(result.outcome, SubmitOutcome.newIssue);
    expect(await count('issues'), 2);
  });

  test('a planned issue is joined and its status returned', () async {
    final first = report('a');
    await repository.submit(first);
    await db.doc('issues/${first.ids.issueId}').update({'status': 'planned'});
    final result = await repository.submit(report('b'));
    expect(result.outcome, SubmitOutcome.joined);
    expect(result.status, IssueStatus.planned);
  });

  test('a fixed issue is not joined and not changed', () async {
    final first = report('a');
    await repository.submit(first);
    await db.doc('issues/${first.ids.issueId}').update({'status': 'fixed'});
    final result = await repository.submit(report('b'));
    expect(result.outcome, SubmitOutcome.newIssue);
    expect((await read('issues/${first.ids.issueId}'))!['reportersCount'], 1);
  });

  test('the same resident again: saved, not counted', () async {
    final first = report('a');
    await repository.submit(first);
    final result = await repository.submit(report('a', north: 5));
    expect(result.outcome, SubmitOutcome.alreadyReported);
    expect(result.reportersCount, 1);
    expect(await count('reports'), 2);
    expect(await count('photos'), 2);
    expect((await read('issues/${first.ids.issueId}'))!['reportersCount'], 1);
  });

  test('an issue from before SF-9: the first reporter is known', () async {
    final first = report('a');
    await repository.submit(first);
    final record = 'issues/${first.ids.issueId}/reporters/a';
    await db.doc(record).delete(); // Sprint 01 wrote no record

    final result = await repository.submit(report('a'));
    expect(result.outcome, SubmitOutcome.alreadyReported);
    expect(result.reportersCount, 1);
    // The record names the OLD report: the rules can check that it exists.
    expect((await read(record))!['reportId'], first.ids.reportId);

    final other = await repository.submit(report('b'));
    expect(other.outcome, SubmitOutcome.joined);
    expect(other.reportersCount, 2);
  });

  test('"other" never merges and writes no guard', () async {
    for (final user in ['a', 'b']) {
      final result = await repository.submit(
        report(user, type: IssueType.other),
      );
      expect(result.outcome, SubmitOutcome.newIssue);
    }
    expect(await count('issues'), 2);
    expect(await count(Collections.mergeGuards), 0);
  });

  test('a broken issue document does not block a report', () async {
    await db.doc('issues/broken').set({'geohash': encodeGeohash(lat, lng)});
    final result = await repository.submit(report('a'));
    expect(result.outcome, SubmitOutcome.newIssue);
  });

  test(
    'a second repository with the same ids finds the saved report',
    () async {
      await repository.submit(report('a'));
      final second = report('b');
      await repository.submit(second);
      // For example after the answer got lost.
      final result = await FirestoreReportRepository(db).submit(second);
      expect(result.outcome, SubmitOutcome.joined);
      expect(result.reportersCount, 2);
      expect(await count('reports'), 2);
    },
  );

  group('when the transaction fails', () {
    FirestoreReportRepository failing(String code, List<int> attempts) =>
        FirestoreReportRepository(
          db,
          const Duration(seconds: 10),
          SaveHooks(
            beforeCommit: (attempt) async {
              attempts.add(attempt);
              throw FirebaseException(plugin: 'cloud_firestore', code: code);
            },
          ),
        );

    test('permission-denied: 3 attempts, then a new issue', () async {
      await repository.submit(report('a'));
      final attempts = <int>[];
      final result = await failing(
        'permission-denied',
        attempts,
      ).submit(report('b'));
      expect(attempts, [1, 2, 3]);
      expect(result.outcome, SubmitOutcome.newIssue);
      expect(await count('issues'), 2);
      expect(await count('reports'), 2);
    });

    test('no connection: saved as a new issue at once', () async {
      final attempts = <int>[];
      await failing('unavailable', attempts).submit(report('b'));
      expect(attempts, [1]);
      expect(await count('issues'), 1);
    });

    test('permission-denied once: the second attempt joins', () async {
      final first = report('a');
      await repository.submit(first);
      final result = await FirestoreReportRepository(
        db,
        const Duration(seconds: 10),
        SaveHooks(
          beforeCommit: (attempt) async {
            if (attempt > 1) return;
            throw FirebaseException(
              plugin: 'cloud_firestore',
              code: 'permission-denied',
            );
          },
        ),
      ).submit(report('b'));
      expect(result.outcome, SubmitOutcome.joined);
      expect(result.reportersCount, 2);
      expect(await count('issues'), 1);
    });
  });
}
