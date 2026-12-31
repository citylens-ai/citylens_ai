// SF-14: correcting a finding (FR-18), and photos that wait on the phone until
// a worker reviewed them (FR-87).

import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/features/drive_mode/drive_finding.dart';
import 'package:citylens_ai/features/drive_mode/drive_store.dart';
import 'package:citylens_ai/features/drive_mode/findings_box.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'fakes/fake_drive.dart';

const _noAnswer = ClassificationUnavailable(UnavailableReason.timeout);
const _ids = ReportIds(reportId: 'r', issueId: 'i', photoId: 'p');

void main() {
  late DriveRig rig;
  late FindingsBox box;
  setUp(() async {
    rig = DriveRig();
    box = rig.box;
    await box.ready;
  });

  DrivePhoto photo() => DrivePhoto(
    jpeg: Uint8List.fromList([1, 2, 3]),
    takenAt: rig.now,
    point: DriveRig.place,
    accuracyMeters: 5,
  );

  /// Lets the AI and the file work finish.
  Future<void> settle([FindingsBox? of]) async {
    await Future<void>.delayed(Duration.zero);
    await (of ?? box).ready;
  }

  Future<DriveFinding> found([FindingsBox? of]) async {
    (of ?? box).add(photo());
    await settle(of);
    return (of ?? box).findings.last;
  }

  /// The app is closed, and opened again by [user].
  Future<FindingsBox> reopen([String user = 'crew']) async {
    final again = rig.newBox()..onUserChanged(user);
    await settle(again);
    return again;
  }

  group('correcting', () {
    test('the report has the corrected type and severity', () async {
      final finding = await found();
      box.change(finding.corrected(type: IssueType.waste, severity: 5));
      final corrected = box.findings.single;
      expect(corrected.isCorrected, isTrue);
      await box.approve(corrected, languageCode: 'he');
      final report = rig.reports.submitted.single;
      expect(report.type, IssueType.waste);
      expect(report.severity, 5);
      expect(report.descriptionHe, 'he: pothole'); // what the AI wrote
    });

    test('back to what the AI said is not a correction', () async {
      final finding = await found();
      box.change(finding.corrected(type: IssueType.waste, severity: 5));
      box.change(
        finding.corrected(
          type: finding.suggestion.type,
          severity: finding.suggestion.severity,
        ),
      );
      expect(box.findings.single.isCorrected, isFalse);
    });

    test('a place chosen later keeps the correction', () async {
      final finding = await found();
      final corrected = finding.corrected(type: IssueType.waste, severity: 1);
      final moved = corrected.withPoint(const LatLng(32.7, 35.5));
      expect((moved.type, moved.severity), (IssueType.waste, 1));
    });
  });

  group('after the app was closed', () {
    test('findings, corrections and unchecked photos still wait', () async {
      final finding = await found();
      box.change(
        finding
            .corrected(type: IssueType.waste, severity: 5)
            .withPoint(const LatLng(32.7, 35.5)),
      );
      rig.ai.answers.addAll([_noAnswer]);
      box.add(photo());
      await settle();

      final asked = rig.ai.asked.length;
      final again = await reopen();
      final kept = again.findings.single;
      expect(kept.id, finding.id);
      expect((kept.type, kept.severity), (IssueType.waste, 5));
      expect(kept.suggestion.type, IssueType.pothole);
      expect(kept.point, const LatLng(32.7, 35.5));
      expect(kept.photo.jpeg, [1, 2, 3]);
      expect(again.waitingCount, 1);
      expect(rig.ai.asked.length, asked); // only when the worker asks
      again.checkAgain();
      await settle(again);
      expect(again.findings, hasLength(2));
      expect(again.waitingCount, 0);
      expect(rig.store.countOf('crew'), 2);
    });

    test('closed before the file was deleted: still one report', () async {
      final finding = await found();
      final before = Map.of(rig.store.files['crew']!);
      await box.approve(finding, languageCode: 'he');
      await box.ready;
      rig.store.files['crew'] = before;
      final again = await reopen();
      await again.approve(again.findings.single, languageCode: 'he');
      expect({
        for (final r in rig.reports.submitted) r.ids.reportId,
      }, hasLength(1));
    });

    test(
      'nothing is left of a reviewed photo or one without an issue',
      () async {
        await box.approve(await found(), languageCode: 'he');
        final rejected = await found();
        box.reject(rejected);
        rig.ai.answers.add(const NoIssueFound());
        box.add(photo());
        await settle();
        expect(rig.store.countOf('crew'), 0);
        box.undoReject(rejected);
        await box.ready;
        expect(rig.store.countOf('crew'), 1);
        expect((await reopen()).findings, hasLength(1));
      },
    );

    test('deleted waiting photos can come back with "undo"', () async {
      rig.ai.answers.add(_noAnswer);
      box.add(photo());
      await settle();
      final removed = box.removeWaiting();
      await box.ready;
      expect(rig.store.countOf('crew'), 0);
      box.restoreWaiting(removed);
      await box.ready;
      expect(rig.store.countOf('crew'), 1);
    });

    test('a photo that the queue dropped is not kept', () async {
      final small = FindingsBox(
        classifier: rig.ai,
        reports: rig.reports,
        store: rig.store,
        clock: () => rig.now,
        maxWaiting: 1,
      )..onUserChanged('crew');
      rig.ai.answers.addAll([_noAnswer, _noAnswer]);
      for (var i = 0; i < 2; i++) {
        small.add(
          DrivePhoto(jpeg: Uint8List(3), takenAt: rig.now, isAutomatic: true),
        );
        await settle(small);
      }
      expect(small.skippedCount, 1);
      expect(rig.store.countOf('crew'), 1);
    });
  });

  group('seven days', () {
    test('older photos are deleted when the app opens', () async {
      await found();
      rig.now = rig.now.add(const Duration(days: 6, hours: 23));
      expect((await reopen()).findings, hasLength(1));
      rig.now = rig.now.add(const Duration(hours: 1));
      final again = await reopen();
      await again.ready;
      expect(again.findings, isEmpty);
      expect(rig.store.countOf('crew'), 0);
    });

    test('and while it stays open', () async {
      await found();
      rig.now = rig.now.add(const Duration(days: 7));
      await found();
      box.onDriveStarted();
      await settle();
      expect(box.findings, hasLength(1));
      expect(rig.store.countOf('crew'), 1);
    });
  });

  group('another user', () {
    test('a sign-out deletes everything, also from the phone', () async {
      final finding = await found();
      box.onUserChanged(null);
      await box.ready;
      expect(rig.store.files, isEmpty);
      // "Undo" of the old user is still on the screen.
      box.onUserChanged('other');
      box.undoReject(finding);
      box.restoreWaiting([finding.photo]);
      await box.ready;
      expect(box.count, 0);
      expect(rig.store.files, isEmpty);
    });

    test('photos of an earlier account are deleted, never shown', () async {
      await found();
      final other = await reopen('other');
      expect(other.count, 0);
      expect(rig.store.files, isEmpty);
    });

    test('closed in the middle of a sign-out: deleted at the next start, '
        'with nobody signed in', () async {
      await found();
      final again = rig.newBox()..onUserChanged(null);
      await again.ready;
      expect(rig.store.files, isEmpty);
    });
  });

  test('a full phone: the finding stays in memory, and it is said', () async {
    rig.store.isFull = true;
    final finding = await found();
    expect(box.saveFailed, isTrue);
    await box.approve(finding, languageCode: 'he');
    expect(rig.reports.submitted, hasLength(1));
  });

  group('the files', () {
    late Directory phone;
    late DriveFileStore store;
    setUp(() {
      phone = Directory.systemTemp.createTempSync('citylens_drive');
      store = DriveFileStore(privateFolder: () async => phone);
    });
    tearDown(() => phone.deleteSync(recursive: true));

    DrivePhoto withIds(DateTime at) =>
        DrivePhoto(jpeg: Uint8List.fromList([9, 8, 7]), takenAt: at)
          ..ids = _ids;
    List<File> files() =>
        phone.listSync(recursive: true).whereType<File>().toList();

    test('come back as they were, one folder per account', () async {
      final kept = withIds(DateTime(2027, 1, 2));
      await store.save('a/../b', (photo: kept, finding: null));
      final finding = DriveFinding(
        ids: _ids,
        photo: kept,
        suggestion: FakeDriveClassifier.finding(),
        chosenSeverity: 2,
      );
      await store.save('a/../b', (photo: kept, finding: finding));
      expect(files(), hasLength(1));
      final (:photo, finding: read) = (await store.load('a/../b')).single;
      expect(photo.jpeg, [9, 8, 7]);
      expect(photo.point, isNull);
      expect(photo.takenAt, DateTime(2027, 1, 2));
      expect(read!.severity, 2);
      expect(read.chosenType, isNull);
      expect(read.suggestion.descriptionAr, 'ar: pothole');
      expect(await store.load('c'), isEmpty);
    });

    test('a damaged file and half a file are deleted, others stay', () async {
      await store.save('a', (photo: withIds(DateTime(2027)), finding: null));
      final folder = files().single.parent.path;
      final bytes = files().single.readAsBytesSync();
      bytes[bytes.length - 1] ^= 1;
      File('$folder/bad.finding').writeAsBytesSync(bytes);
      File('$folder/half.finding.part').writeAsBytesSync([1]);
      expect(await store.load('a'), hasLength(1));
      expect(files(), hasLength(1));
    });

    test('deleting one, the others, and all', () async {
      for (final user in ['a', 'b']) {
        await store.save(user, (photo: withIds(DateTime(2027)), finding: null));
      }
      await store.deleteOthers('a');
      expect(await store.load('b'), isEmpty);
      expect(await store.load('a'), hasLength(1));
      await store.delete('a', 'r');
      await store.delete('a', 'r'); // already gone
      expect(files(), isEmpty);
      await store.deleteOthers(null);
      expect(phone.listSync(recursive: true), hasLength(1)); // the root
    });
  });
}
