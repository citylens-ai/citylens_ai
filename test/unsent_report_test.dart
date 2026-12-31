// SF-9 (NFR-12): a report is not lost when the app is closed while it shows
// "Sending…". Every "phone" here is a real folder; "reopened" is a new
// repository on the same folder and the same server.

import 'dart:async';
import 'dart:io';

import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/report/safe_report_repository.dart';
import 'package:citylens_ai/features/report/unsent_report_store.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_report_repository.dart';

Future<T> never<T>() => Completer<T>().future;

/// Saves nothing itself and answers what the test wants.
class ScriptedRepository extends FakeReportRepository {
  ScriptedRepository(this.answer);
  Future<SubmitResult> Function(NewReport report) answer;
  final List<NewReport> sent = [];

  @override
  Future<SubmitResult> submit(NewReport report) {
    sent.add(report);
    return answer(report);
  }
}

void main() {
  late FakeFirebaseFirestore server;
  late Directory phone;
  late UnsentReportStore store;
  var now = DateTime(2026, 12, 23, 12);

  setUp(() {
    server = FakeFirebaseFirestore();
    phone = Directory.systemTemp.createTempSync('citylens_unsent');
    store = UnsentReportStore(privateFolder: () async => phone);
    now = DateTime(2026, 12, 23, 12);
  });
  tearDown(() => phone.deleteSync(recursive: true));

  SafeReportRepository app([SaveHooks hooks = const SaveHooks()]) =>
      SafeReportRepository(
        FirestoreReportRepository(server, const Duration(seconds: 10), hooks),
        store: store,
        clock: () => now,
      );
  SafeReportRepository scripted(ScriptedRepository inner) =>
      SafeReportRepository(inner, store: store, clock: () => now);

  NewReport report(
    String userId, {
    String id = '1',
    IssueType type = IssueType.pothole,
    String description = 'text',
    int bytes = 100,
    int extras = 0,
  }) => NewReport(
    ids: ReportIds(
      reportId: 'report-$userId-$id',
      issueId: 'issue-$userId-$id',
      photoId: 'photo-$userId-$id',
      extraPhotoIds: [for (var i = 0; i < extras; i++) 'extra$i-$userId-$id'],
    ),
    userId: userId,
    type: type,
    severity: 4,
    lat: 32.71,
    lng: 35.56,
    description: description,
    descriptionHe: 'תיאור',
    descriptionAr: 'وصف',
    descriptionEn: null,
    classificationPending: true,
    jpeg: Uint8List.fromList([for (var i = 0; i < bytes; i++) i % 256]),
    extraJpegs: [
      for (var i = 0; i < extras; i++)
        Uint8List.fromList([9, i, ...List.filled(i, 7)]),
    ],
  );

  Future<int> count(String collection) async =>
      (await server.collection(collection).get()).size;
  Future<int> reporters(String issueId) async =>
      (await server.doc('issues/$issueId').get()).data()!['reportersCount'];
  List<File> files() => [
    for (final entry in phone.listSync(recursive: true))
      if (entry is File) entry,
  ];

  /// Taps "Send", and kills the app before anything reached the server.
  Future<void> killWhileSending(NewReport report) async {
    final inTransaction = Completer<void>();
    final killed = app(
      SaveHooks(
        beforeCommit: (_) {
          inTransaction.complete();
          return never();
        },
      ),
    );
    unawaited(killed.submit(report));
    await inTransaction.future;
  }

  /// Taps "Send": the server saves it, but the app is killed before it knows.
  Future<void> killAfterSaving(NewReport report) async {
    final saved = Completer<void>();
    final killed = app(
      SaveHooks(
        afterCommit: () {
          saved.complete();
          return never();
        },
      ),
    );
    unawaited(killed.submit(report));
    await saved.future;
  }

  group('killed during "Sending…"', () {
    test('an old "other" report without a description is still sent', () async {
      await killWhileSending(
        report('a', type: IssueType.other, description: ''),
      );
      expect(await count('reports'), 0);
      final reopened = app();
      await reopened.sendUnsent('a');
      final saved = (await server.collection('reports').get()).docs.single;
      expect(saved.data()['type'], IssueType.other.code);
      expect(saved.data()['description'], '');
      expect(files(), isEmpty);
    });

    test('the report is there after reopening, and is sent', () async {
      await killWhileSending(report('a'));
      expect(await count('reports'), 0);

      final reopened = app();
      final waiting = (await reopened.watchMyReports('a').first).single;
      expect(waiting.id, 'report-a-1');
      expect(waiting.waitingToSend, isTrue);

      await reopened.sendUnsent('a');
      final sent = (await reopened.watchMyReports('a').first).single;
      expect(sent.id, 'report-a-1');
      expect(sent.waitingToSend, isFalse);
      expect(await count('photos'), 1);
      expect(files(), isEmpty);
    });

    test('with three photos: all of them are sent together (FR-73)', () async {
      await killWhileSending(report('a', extras: 2));
      expect(await count('photos'), 0);
      await app().sendUnsent('a');
      final sent = (await app().watchMyReports('a').first).single;
      expect(sent.extraPhotoIds, ['extra0-a-1', 'extra1-a-1']);
      for (final id in [sent.photoId, ...sent.extraPhotoIds]) {
        final photo = (await server.doc('photos/$id').get()).data()!;
        expect(photo['reportId'], sent.id);
        expect(photo['issueId'], sent.issueId);
      }
      expect(await count('photos'), 3);
      expect(files(), isEmpty);
    });

    test('it joins an open issue when it is sent later', () async {
      await app().submit(report('b'));
      await killWhileSending(report('a'));
      await app().sendUnsent('a');
      expect(await count('issues'), 1);
      expect(await reporters('issue-b-1'), 2);
    });

    test('the issue was closed meanwhile: a new issue', () async {
      await app().submit(report('b'));
      await killWhileSending(report('a'));
      await server.doc('issues/issue-b-1').update({'status': 'fixed'});
      await app().sendUnsent('a');
      expect(await count('issues'), 2);
      expect(await reporters('issue-b-1'), 1);
      expect(await reporters('issue-a-1'), 1);
    });

    test(
      'the same resident reported it on another phone: counted once',
      () async {
        await app().submit(report('b'));
        await killWhileSending(report('a'));
        final otherPhone = FirestoreReportRepository(server);
        await otherPhone.submit(report('a', id: '2'));
        await app().sendUnsent('a');
        expect(await reporters('issue-b-1'), 2);
        expect(await count('reports'), 3);
      },
    );

    test('killed again while sending it later: still not lost', () async {
      await killWhileSending(report('a'));
      final inTransaction = Completer<void>();
      final killedAgain = app(
        SaveHooks(
          beforeCommit: (_) {
            inTransaction.complete();
            return never();
          },
        ),
      );
      unawaited(killedAgain.sendUnsent('a'));
      await inTransaction.future;
      await app().sendUnsent('a');
      expect(await count('reports'), 1);
      expect(files(), isEmpty);
    });
  });

  group('killed after the server saved it', () {
    test('a new issue: nothing is saved twice', () async {
      await killAfterSaving(report('a'));
      expect(files(), hasLength(1));
      await app().sendUnsent('a');
      expect(await count('issues'), 1);
      expect(await count('reports'), 1);
      expect(await count('photos'), 1);
      expect(await reporters('issue-a-1'), 1);
      expect(files(), isEmpty);
    });

    test('a joined issue: the count goes up once', () async {
      await app().submit(report('b'));
      await killAfterSaving(report('a'));
      await app().sendUnsent('a');
      await app().sendUnsent('a');
      expect(await reporters('issue-b-1'), 2);
      expect(await count('reports'), 2);
    });

    test('in "My reports" it is one report, not waiting', () async {
      await killAfterSaving(report('a'));
      final reports = await app().watchMyReports('a').first;
      expect(reports.single.waitingToSend, isFalse);
    });
  });

  group('accounts', () {
    test('another account does not see it and does not send it', () async {
      await killWhileSending(report('a'));
      final other = app();
      expect(await other.watchMyReports('b').first, isEmpty);
      await other.sendUnsent('b');
      expect(await count('reports'), 0);

      // The first resident comes back.
      await other.sendUnsent('a');
      expect(await count('reports'), 1);
    });

    test('a file in the folder of another account is not used', () async {
      await store.save(report('a'), now);
      await store.save(report('b'), now);
      final [first, second] = files();
      first.copySync(second.path);
      second.copySync(first.path);
      final loaded = [...await store.load('a'), ...await store.load('b')];
      expect(loaded, hasLength(1));
    });

    test(
      'signed out while sending: kept, not given to the next account',
      () async {
        String? signedIn = 'a';
        final repository = SafeReportRepository(
          FirestoreReportRepository(
            server,
            const Duration(seconds: 10),
            SaveHooks(
              beforeCommit: (_) async {
                signedIn = 'b';
                throw FirebaseException(
                  plugin: 'cloud_firestore',
                  code: 'permission-denied',
                );
              },
            ),
          )..currentUserId = () => signedIn,
          store: store,
        );
        await expectLater(
          repository.submit(report('a')),
          throwsA(isA<SignedOutException>()),
        );
        expect(await count('reports'), 0);
        expect(files(), hasLength(1));

        // Even when asked, it is not sent in the name of "b".
        await repository.sendUnsent('a');
        expect(await count('reports'), 0);
        expect(files(), hasLength(1));
      },
    );
  });

  group('when the copy may be deleted', () {
    test('sent, or in the queue of Firestore: deleted', () async {
      for (final outcome in SubmitOutcome.values) {
        final inner = ScriptedRepository((_) async {
          expect(files(), hasLength(1), reason: 'saved before sending');
          return SubmitResult(outcome);
        });
        await scripted(inner).submit(report('a'));
        expect(files(), isEmpty, reason: outcome.name);
      }
    });

    test('not certain that it is in the queue: kept and sent again', () async {
      final inner = ScriptedRepository(
        (_) async =>
            const SubmitResult(SubmitOutcome.savedOffline, isSafe: false),
      );
      final repository = scripted(inner);
      final result = await repository.submit(report('a'));
      expect(result.outcome, SubmitOutcome.savedOffline);
      expect(files(), hasLength(1));
      await repository.sendUnsent('a');
      expect(inner.sent, hasLength(2));
      expect(inner.sent.map((r) => r.ids.reportId).toSet(), hasLength(1));
    });

    test('refused by the server: kept 14 days, then deleted', () async {
      final inner = ScriptedRepository(
        (_) async => throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        ),
      );
      final repository = scripted(inner);
      await expectLater(
        repository.submit(report('a')),
        throwsA(isA<FirebaseException>()),
      );
      now = now.add(const Duration(days: 13));
      await repository.sendUnsent('a');
      expect(files(), hasLength(1));
      now = now.add(const Duration(days: 1));
      await repository.sendUnsent('a');
      expect(files(), isEmpty);
    });

    test('older than 14 days without a refusal: still sent', () async {
      await killWhileSending(report('a'));
      now = now.add(const Duration(days: 60));
      await app().sendUnsent('a');
      expect(await count('reports'), 1);
      expect(files(), isEmpty);
    });

    test('the resident took another photo instead: not sent later', () async {
      final repository = scripted(
        ScriptedRepository((_) async => throw StateError('failed')),
      );
      await expectLater(repository.submit(report('a')), throwsStateError);
      await repository.discard('a', report('a').ids);
      expect(files(), isEmpty);
    });

    test('invalid data is never kept', () {
      expect(() => app().submit(report('a', bytes: 0)), throwsArgumentError);
      expect(files(), isEmpty);
    });
  });

  group('phone storage', () {
    test('full: the report is still sent', () async {
      final repository = SafeReportRepository(
        FirestoreReportRepository(server),
        store: UnsentReportStore(
          privateFolder: () async =>
              throw const FileSystemException('No space left on device'),
        ),
      );
      final result = await repository.submit(report('a'));
      expect(result.outcome, SubmitOutcome.newIssue);
      expect((await repository.watchMyReports('a').first), hasLength(1));
      await repository.sendUnsent('a');
      expect(await count('reports'), 1);
    });

    test('full, and no answer: never says that it is saved', () {
      final repository = SafeReportRepository(
        ScriptedRepository(
          (_) async =>
              const SubmitResult(SubmitOutcome.savedOffline, isSafe: false),
        ),
        store: UnsentReportStore(
          privateFolder: () async => throw const FileSystemException('full'),
        ),
      );
      expect(
        repository.submit(report('a')),
        throwsA(isA<ReportNotSavedException>()),
      );
    });

    test('no private folder (iOS for now): works as before', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final repository = SafeReportRepository(
        FirestoreReportRepository(server),
      );
      await repository.submit(report('a'));
      await repository.sendUnsent('a');
      expect(await repository.watchMyReports('a').first, hasLength(1));
      await expectLater(
        const UnsentReportStore().load('a'),
        throwsA(isA<MissingPluginException>()),
      );
    });

    test('a damaged file is deleted, the others are sent', () async {
      await killWhileSending(report('a'));
      await killWhileSending(report('a', id: '2', type: IssueType.waste));
      await killWhileSending(report('a', id: '3', type: IssueType.brokenLight));
      final byName = {
        for (final file in files()) file.uri.pathSegments.last: file,
      };
      final flipped = byName['report-a-1.report']!;
      flipped.writeAsBytesSync(flipped.readAsBytesSync()..[50] ^= 1);
      final cut = byName['report-a-2.report']!;
      cut.writeAsBytesSync(cut.readAsBytesSync().sublist(0, 30));

      await app().sendUnsent('a');
      final sent = await app().watchMyReports('a').first;
      expect(sent.map((r) => r.id), ['report-a-3']);
      expect(files(), isEmpty);
    });

    test('a save that was cut off: ignored, later deleted', () async {
      await store.save(report('a'), now);
      final part = File('${files().single.path}.part')
        ..writeAsBytesSync([1, 2, 3]);
      expect(await store.load('a'), hasLength(1));
      expect(part.existsSync(), isTrue, reason: 'may be running now');
      part.setLastModifiedSync(
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      expect(await store.load('a'), hasLength(1));
      expect(part.existsSync(), isFalse);
    });
  });

  group('file format', () {
    test('everything comes back, up to the largest photo', () {
      final before = report('a', bytes: Photo.maxBytes - 1);
      final after = decodeUnsentReport(encodeUnsentReport(before, now))!;
      expect(after.savedAt, now);
      expect(after.report.ids.reportId, before.ids.reportId);
      expect(after.report.ids.issueId, before.ids.issueId);
      expect(after.report.ids.photoId, before.ids.photoId);
      expect(after.report.userId, 'a');
      expect(after.report.type, before.type);
      expect(after.report.severity, 4);
      expect((after.report.lat, after.report.lng), (before.lat, before.lng));
      expect(after.report.description, 'text');
      expect(after.report.descriptionHe, before.descriptionHe);
      expect(after.report.descriptionAr, before.descriptionAr);
      expect(after.report.descriptionEn, isNull);
      expect(after.report.classificationPending, isTrue);
      expect(after.report.jpeg, before.jpeg);
    });

    // A report can wait on the phone during an app update. If this fails,
    // the format changed: raise the version, and keep reading version 1.
    test('a file of version 1 can still be read', () {
      const version1 =
          'e3e3e16b01000000fd7b2273617665644174223a313739383030303030303030'
          '302c227265706f72744964223a227265706f72742d612d31222c226973737565'
          '4964223a2269222c2270686f746f4964223a2270222c22757365724964223a22'
          '61222c2274797065223a22706f74686f6c65222c227365766572697479223a34'
          '2c226c6174223a33322e37312c226c6e67223a33352e35362c22646573637269'
          '7074696f6e223a2274657874222c226465736372697074696f6e4865223a2222'
          '2c226465736372697074696f6e4172223a22222c226465736372697074696f6e'
          '456e223a6e756c6c2c22636c617373696669636174696f6e50656e64696e6722'
          '3a747275657d000102';
      final bytes = Uint8List.fromList([
        for (var i = 0; i < version1.length; i += 2)
          int.parse(version1.substring(i, i + 2), radix: 16),
      ]);
      final unsent = decodeUnsentReport(bytes)!;
      expect(unsent.report.ids.reportId, 'report-a-1');
      expect(unsent.report.type, IssueType.pothole);
      expect(unsent.report.jpeg, [0, 1, 2]);
    });

    test('three photos come back in their order, as version 2 (FR-73)', () {
      final before = report('a', extras: 2);
      final bytes = encodeUnsentReport(before, now);
      expect(bytes[4], 2);
      final after = decodeUnsentReport(bytes)!.report;
      expect(after.ids.extraPhotoIds, before.ids.extraPhotoIds);
      expect(after.jpeg, before.jpeg);
      expect(after.extraJpegs, before.extraJpegs);
    });

    test('one photo is still version 1, so version 0.2 can read it', () {
      expect(encodeUnsentReport(report('a'), now)[4], 1);
    });

    test('a file of a newer version is left alone', () async {
      await store.save(report('a'), now);
      final file = files().single;
      final newer = encodeUnsentReport(report('a'), now, version: 3);
      file.writeAsBytesSync(newer);
      expect(await store.load('a'), isEmpty);
      expect(file.existsSync(), isTrue);
    });
  });

  group('"My reports"', () {
    test('a report shows while it is sent, and never disappears', () async {
      final answer = Completer<void>();
      final inner = ScriptedRepository((_) async {
        await answer.future;
        return const SubmitResult(SubmitOutcome.joined);
      });
      final repository = scripted(inner);
      final seen = <String>[];
      final subscription = repository
          .watchMyReports('a')
          .listen(
            (reports) => seen.add(
              reports.map((r) => '${r.id} ${r.waitingToSend}').join(),
            ),
          );
      await pumpEventQueue();
      final sending = repository.submit(report('a'));
      while (seen.isEmpty || seen.last.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(seen.last, 'report-a-1 true');
      answer.complete();
      await sending;
      await pumpEventQueue();
      expect(seen.last, 'report-a-1 true');
      inner.putReport(
        Report(
          id: 'report-a-1',
          userId: 'a',
          issueId: 'issue-of-b',
          photoId: 'p',
          type: IssueType.pothole,
          description: '',
          createdAt: now,
        ),
      );
      await pumpEventQueue();
      expect(seen.last, 'report-a-1 false');
      expect(seen.skipWhile((s) => s.isEmpty), isNot(contains('')));
      unawaited(subscription.cancel()); // the fake never completes it
    });
  });
}
