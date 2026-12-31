// SF-12: when a photo may be taken, the daily limit, and what happens to every
// photo until it is a report or deleted.

import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/features/drive_mode/daily_photo_limit.dart';
import 'package:citylens_ai/features/drive_mode/drive_camera.dart';
import 'package:citylens_ai/features/drive_mode/drive_config.dart';
import 'package:citylens_ai/features/drive_mode/drive_controller.dart';
import 'package:citylens_ai/features/drive_mode/drive_finding.dart';
import 'package:citylens_ai/features/drive_mode/drive_motion.dart';
import 'package:citylens_ai/features/drive_mode/findings_box.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:firebase_ai/firebase_ai.dart' show QuotaExceeded;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_drive.dart';

const _noAnswer = ClassificationUnavailable(UnavailableReason.timeout);
const _noQuota = ClassificationUnavailable(UnavailableReason.quota);

DrivePhoto _photo({double? accuracy = 5, LatLng? point = DriveRig.place}) =>
    DrivePhoto(
      jpeg: Uint8List.fromList([1, 2, 3]),
      takenAt: DateTime(2027),
      point: point,
      accuracyMeters: accuracy,
    );

/// Lets everything that is waiting finish.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('standing or moving', () {
    final start = DateTime(2027);
    GpsFix fix(double seconds, {double? speed, double metres = 0}) => GpsFix(
      point: LatLng(32.71 + metres / 111320, 35.56),
      accuracyMeters: 5,
      time: start.add(Duration(milliseconds: (seconds * 1000).round())),
      speed: speed,
    );
    DriveMotion after(List<GpsFix> fixes, {double wait = 0}) {
      final detector = MotionDetector();
      fixes.forEach(detector.add);
      final last = fixes.lastOrNull?.time ?? start;
      return detector.at(
        last.add(Duration(milliseconds: (wait * 1000).round())),
      );
    }

    test('no position yet: no signal', () {
      expect(after([]), DriveMotion.noSignal);
    });
    test('standing only after 2 seconds below 5 km/h', () {
      expect(after([fix(0, speed: 0)]), DriveMotion.moving);
      expect(after([fix(0, speed: 0), fix(1, speed: 1)]), DriveMotion.moving);
      expect(
        after([fix(0, speed: 0), fix(1, speed: 1), fix(2, speed: 1.3)]),
        DriveMotion.standing,
      );
    });
    test('waiting without new positions does not make it standing', () {
      expect(after([fix(0, speed: 0)], wait: 3), DriveMotion.moving);
    });
    test('one fast position starts the 2 seconds again', () {
      final fixes = [
        for (var i = 0; i < 5; i++) fix(i * 1.0, speed: 0),
        fix(5, speed: 1.4), // 5.04 km/h
      ];
      expect(after(fixes), DriveMotion.moving);
      fixes.addAll([fix(6, speed: 0), fix(7, speed: 0)]);
      expect(after(fixes), DriveMotion.moving);
      expect(after([...fixes, fix(8, speed: 0)]), DriveMotion.standing);
    });
    test('5 seconds without a position: no signal, and then not standing', () {
      final fixes = [for (var i = 0; i < 4; i++) fix(i * 1.0, speed: 0)];
      expect(after(fixes, wait: 4.9), DriveMotion.standing);
      expect(after(fixes, wait: 5), DriveMotion.noSignal);
      expect(after([...fixes, fix(20, speed: 0)]), DriveMotion.moving);
    });
    test('unknown speed: from the distance', () {
      expect(after([fix(0), fix(1), fix(2), fix(3)]), DriveMotion.standing);
      expect(
        after([fix(0), fix(1, metres: 9), fix(2, metres: 18)]),
        DriveMotion.moving,
      );
    });
  });

  group('daily limit', () {
    test('counts per day, also after the app was closed', () async {
      var now = DateTime(2027, 1, 3, 23, 50);
      DailyPhotoLimit open() => DailyPhotoLimit(max: 2, clock: () => now);
      final first = open();
      await first.load();
      await first.countPhoto();
      expect(first.isReached, isFalse);
      final second = open();
      await second.load();
      expect(second.usedToday, 1);
      await second.countPhoto();
      expect(second.isReached, isTrue);
      now = DateTime(2027, 1, 4, 0, 10);
      expect(second.isReached, isFalse);
      final third = open();
      await third.load();
      expect(third.usedToday, 0);
    });
    test('150 photos', () => expect(DailyPhotoLimit().max, 150));
  });

  group('taking a photo', () {
    late DriveRig rig;
    late DriveController drive;

    Future<void> begin({int maxPhotos = maxPhotosPerDay}) async {
      rig = DriveRig(maxPhotos: maxPhotos);
      drive = DriveController(rig.services)..start();
      addTearDown(() {
        drive.dispose();
      });
      await settle();
    }

    test('only while the vehicle stands', () async {
      await begin();
      expect(drive.block, CaptureBlock.noSignal);
      await drive.capture();
      rig.move();
      expect(drive.block, CaptureBlock.moving);
      expect(drive.preview, isNull);
      await drive.capture();
      expect(rig.camera.photos, 0);

      rig.stand();
      expect(drive.block, isNull);
      expect(drive.preview, isNotNull);
      await drive.capture();
      expect(rig.camera.photos, 1);

      rig.move();
      expect(drive.block, CaptureBlock.moving);
      rig.now = rig.now.add(signalLostAfter);
      expect(drive.block, CaptureBlock.noSignal);
    });

    test('the AI gets only the blurred photo, with the place of the '
        'photo', () async {
      await begin();
      rig.stand();
      await drive.capture();
      await settle();
      expect(rig.processor.processedPaths, hasLength(1));
      expect(rig.ai.asked.single, same(rig.processor.result));
      final finding = rig.box.findings.single;
      expect(finding.photo.jpeg, same(rig.processor.result));
      expect(finding.point, DriveRig.place);
      expect(finding.needsPlace, isFalse);
      expect(drive.photosTaken, 1);
    });

    test('a photo that cannot be blurred is not used', () async {
      await begin();
      rig.stand();
      rig.processor.failNext = PhotoProcessingFailure.textDetectionFailed;
      await drive.capture();
      await settle();
      expect(rig.ai.asked, isEmpty);
      expect(rig.box.waitingCount, 0);
      expect(drive.lastPhotoFailed, isTrue);
      expect(rig.limit.usedToday, 0);
      expect(drive.block, isNull); // can try again
    });

    test('one at a time', () async {
      await begin();
      rig.stand();
      rig.processor.hold = Completer();
      final first = drive.capture();
      await settle();
      expect(drive.block, CaptureBlock.takingPhoto);
      await drive.capture();
      rig.processor.hold!.complete();
      await first;
      expect(rig.camera.photos, 1);
    });

    test('stops at the daily limit', () async {
      await begin(maxPhotos: 2);
      for (var i = 0; i < 3; i++) {
        rig.stand();
        await drive.capture();
      }
      expect(rig.camera.photos, 2);
      expect(drive.block, CaptureBlock.dailyLimit);
    });

    test('stops when the AI quota is used up; a new drive asks '
        'again', () async {
      await begin();
      rig.ai.answers.add(_noQuota);
      rig.stand();
      await drive.capture();
      await settle();
      expect(drive.block, CaptureBlock.aiQuota);
      expect(rig.box.waitingCount, 1); // the photo is not lost
      await drive.capture();
      expect(rig.camera.photos, 1);

      final next = DriveController(rig.services)..start();
      addTearDown(next.dispose);
      await settle();
      expect(rig.box.findings, hasLength(1));
      expect(next.block, isNot(CaptureBlock.aiQuota));
    });

    test('stops while too many photos wait for the AI', () async {
      await begin();
      rig.ai.hold = Completer();
      for (var i = 0; i < maxWaitingPhotos + 1; i++) {
        rig.stand();
        await drive.capture();
      }
      expect(rig.camera.photos, maxWaitingPhotos);
      expect(drive.block, CaptureBlock.waitingForAi);
      rig.ai.hold!.complete();
      await settle();
      expect(drive.block, isNull);
      expect(rig.box.findings, hasLength(maxWaitingPhotos));
    });

    test('a drive that ends during the blur keeps the photo, but not for '
        'another user', () async {
      await begin();
      Future<void> endDuringBlur(void Function() then) async {
        final drive = DriveController(rig.services)..start();
        await settle();
        rig.stand();
        rig.processor.hold = Completer();
        final photo = drive.capture();
        await settle();
        drive.dispose();
        then();
        rig.processor.hold!.complete();
        await photo;
        await settle();
      }

      await endDuringBlur(() {});
      expect(rig.box.findings, hasLength(1));
      await endDuringBlur(() => rig.box.onUserChanged('other'));
      expect(rig.box.findings, isEmpty);
      expect(rig.box.waitingCount, 0);
    });

    test('the camera is free while the app is not in front', () async {
      await begin();
      rig.stand();
      drive.pause();
      expect(rig.camera.isOpen, isFalse);
      expect(drive.block, CaptureBlock.cameraOpening);
      await drive.resume();
      expect(rig.camera.isOpen, isTrue);
      expect(drive.block, isNull);
    });

    test('the permission dialog pauses the app: the camera opens '
        'once', () async {
      rig = DriveRig();
      rig.camera.hold = Completer();
      drive = DriveController(rig.services)..start();
      addTearDown(() => drive.dispose());
      drive.pause();
      final resumed = drive.resume();
      expect(rig.camera.opened, 1);
      rig.camera.hold!.complete();
      await resumed;
      expect(rig.camera.opened, 1);
      expect(rig.camera.isOpen, isTrue);
    });

    test('opened in the background: closed again', () async {
      rig = DriveRig();
      rig.camera.hold = Completer();
      drive = DriveController(rig.services)..start();
      drive.pause();
      rig.camera.hold!.complete();
      await settle();
      expect(rig.camera.isOpen, isFalse);
      drive.dispose();
    });

    test('no camera and no location say why, and can be tried '
        'again', () async {
      rig = DriveRig();
      rig.camera.problem = DriveCameraProblem.noPermission;
      drive = DriveController(rig.services)..start();
      addTearDown(() => drive.dispose());
      await settle();
      expect(drive.block, CaptureBlock.cameraProblem);
      rig.camera.problem = null;
      rig.positions.fail(
        const LocationException(LocationFailure.permissionDenied),
      );
      expect(drive.locationProblem, LocationFailure.permissionDenied);
      drive.tryAgain();
      await settle();
      expect(rig.positions.watched, 2);
      rig.stand();
      expect(drive.locationProblem, isNull);
      expect(drive.block, isNull);
    });

    test('everything stops when the drive ends', () async {
      await begin();
      final other = DriveController(rig.services)..start();
      await settle();
      other.dispose();
      expect(rig.camera.isOpen, isFalse);
      expect(rig.positions.isWatched, isFalse);
    });
  });

  group('findings', () {
    late DriveRig rig;
    setUp(() => rig = DriveRig());

    Future<void> check(List<ClassificationOutcome> answers) async {
      rig.ai.answers.addAll(answers);
      for (final _ in answers) {
        rig.box.add(_photo());
      }
      await settle();
    }

    test('a photo without an issue is deleted at once', () async {
      await check(const [NoIssueFound()]);
      expect(rig.box.findings, isEmpty);
      expect(rig.box.waitingCount, 0);
      expect(rig.box.last, LastCheck.noIssue);
      expect(rig.reports.submitCalls, 0);
    });

    test('below 0.5 it is not a finding; below 0.75 it is first', () async {
      await check([
        FakeDriveClassifier.finding(confidence: 0.49),
        FakeDriveClassifier.finding(confidence: 0.9),
        FakeDriveClassifier.finding(type: IssueType.waste, confidence: 0.5),
      ]);
      expect(
        [for (final f in rig.box.findings) (f.suggestion.type, f.isUnsure)],
        [(IssueType.waste, true), (IssueType.pothole, false)],
      );
    });

    test('without an answer the photo waits and is asked again', () async {
      await check(const [_noAnswer]);
      expect(rig.box.waitingCount, 1);
      expect(rig.box.last, LastCheck.noAnswer);
      rig.box.checkAgain();
      await settle();
      expect(rig.box.waitingCount, 0);
      expect(rig.box.findings, hasLength(1));
    });

    test('one difficult photo does not stop the others, and is asked 3 '
        'times by itself', () async {
      final difficult = _photo();
      rig.box.add(difficult);
      rig.ai.answers.add(_noAnswer);
      await settle();
      expect(difficult.attempts, 1);
      for (var i = 0; i < 4; i++) {
        final asked = difficult.attempts;
        // It is asked again first, and then the new photo.
        rig.ai.answers.addAll([if (asked < 3) _noAnswer]);
        rig.box.add(_photo());
        await settle();
        expect(rig.box.findings, hasLength(i + 1));
        expect(rig.box.waitingCount, 1);
      }
      expect(difficult.attempts, 3);
      rig.box.checkAgain(); // the worker asks
      await settle();
      expect(rig.box.waitingCount, 0);
    });

    test('nothing is asked again after "no quota"', () async {
      await check(const [_noQuota]);
      rig.box.add(_photo());
      await settle();
      expect(rig.ai.asked, hasLength(1));
      expect(rig.box.waitingCount, 2);
    });

    test('approve sends the worker\'s own report', () async {
      await check([
        FakeDriveClassifier.finding(type: IssueType.waste, severity: 2),
      ]);
      final finding = rig.box.findings.single;
      final result = await rig.box.approve(finding, languageCode: 'he');
      expect(result!.outcome, SubmitOutcome.newIssue);
      expect(rig.box.findings, isEmpty);
      final report = rig.reports.reports.values.single;
      expect(report.userId, 'crew');
      expect(report.type, IssueType.waste);
      expect(report.description, 'he: waste');
      final issue = rig.issues.issues.values.single;
      expect(issue.severity, 2);
      expect(issue.classificationPending, isFalse);
      expect(issue.lat, DriveRig.place.latitude);
    });

    test('approve twice saves once', () async {
      await check([FakeDriveClassifier.finding()]);
      final finding = rig.box.findings.single;
      rig.reports.holdWrites = Completer();
      final first = rig.box.approve(finding, languageCode: 'he');
      expect(rig.box.isSending(finding), isTrue);
      expect(await rig.box.approve(finding, languageCode: 'he'), isNull);
      rig.reports.holdWrites!.complete();
      await first;
      expect(rig.reports.submitCalls, 1);
    });

    test('after an error the finding still waits, with the same '
        'ids', () async {
      await check([FakeDriveClassifier.finding()]);
      final finding = rig.box.findings.single;
      rig.reports.failNextWrite = Exception('refused');
      await expectLater(
        rig.box.approve(finding, languageCode: 'he'),
        throwsException,
      );
      expect(rig.box.findings.single.id, finding.id);
      expect(rig.box.isSending(finding), isFalse);
      await rig.box.approve(rig.box.findings.single, languageCode: 'he');
      expect(rig.reports.reports.keys, [finding.id]);
    });

    test('reject deletes, and undo brings it back', () async {
      await check([FakeDriveClassifier.finding()]);
      final finding = rig.box.findings.single;
      rig.box.reject(finding);
      expect(rig.box.findings, isEmpty);
      rig.box
        ..undoReject(finding)
        ..undoReject(finding);
      expect(rig.box.findings, [finding]);
      expect(rig.reports.submitCalls, 0);
    });

    test('a missing or rough place must be chosen first', () async {
      for (final photo in [
        _photo(point: null, accuracy: null),
        _photo(accuracy: 51),
      ]) {
        rig.box.add(photo);
        await settle();
        final finding = rig.box.findings.single;
        expect(finding.needsPlace, isTrue);
        await expectLater(
          rig.box.approve(finding, languageCode: 'he'),
          throwsStateError,
        );
        const chosen = LatLng(32.7, 35.5);
        rig.box.setPlace(finding, finding.withPoint(chosen));
        final moved = rig.box.findings.single;
        expect((moved.needsPlace, moved.point), (false, chosen));
        await rig.box.approve(moved, languageCode: 'he');
      }
      expect(rig.reports.reports, hasLength(2));
    });

    test('another user finds nothing, also not a late answer', () async {
      await check([FakeDriveClassifier.finding()]);
      rig.ai.hold = Completer();
      rig.box.add(_photo());
      rig.box.onUserChanged(null);
      rig.ai.hold!.complete();
      await settle();
      rig.box.onUserChanged('other');
      expect(rig.box.findings, isEmpty);
      expect(rig.box.waitingCount, 0);
    });
  });

  group('the AI service of drive mode', () {
    test('a used-up quota is known, and never asked twice', () async {
      var calls = 0;
      for (final maxCalls in [1, 2]) {
        calls = 0;
        final service = GeminiClassificationService(
          maxCalls: maxCalls,
          modelCall: (_) async {
            calls++;
            throw QuotaExceeded('quota');
          },
        );
        final answer = await service.classify(Uint8List(1));
        expect(
          (answer as ClassificationUnavailable).reason,
          UnavailableReason.quota,
        );
        expect(calls, 1);
      }
    });
    test('one call per photo', () async {
      var calls = 0;
      final service = GeminiClassificationService(
        maxCalls: 1,
        modelCall: (_) async {
          calls++;
          throw StateError('server');
        },
      );
      final answer = await service.classify(Uint8List(1));
      expect(answer, isA<ClassificationUnavailable>());
      expect(calls, 1);
    });
  });
}
