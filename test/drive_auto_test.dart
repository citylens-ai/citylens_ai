// SF-13 (FR-15): automatic photos along a fake GPS route.

import 'dart:async';
import 'dart:math';

import 'package:citylens_ai/features/drive_mode/drive_config.dart';
import 'package:citylens_ai/features/drive_mode/drive_controller.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes/fake_drive.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late DriveRig rig;
  late DriveController drive;

  Future<void> begin({int maxPhotos = maxPhotosPerDay}) async {
    rig = DriveRig(maxPhotos: maxPhotos);
    final started = drive = DriveController(rig.services)..start();
    addTearDown(started.dispose);
    await settle();
    rig.fix(point: rig.onRoad, speed: 0);
  }

  int photos() => rig.camera.photos;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('normal drive', () {
    test('500 m: 10 photos, one more or less is allowed (US-5)', () async {
      for (final kmh in [15.0, 20.0, 25.0]) {
        await begin();
        await rig.drive(500, kmh: kmh);
        expect(photos(), inInclusiveRange(9, 11), reason: '$kmh km/h');
        expect(rig.box.findings, hasLength(photos()));
        expect(rig.box.findings.first.photo.isAutomatic, isTrue);
      }
    });

    test('never less than 7 seconds between two photos', () async {
      await begin();
      final times = <DateTime>[];
      drive.addListener(() {
        if (photos() > times.length) times.add(rig.now);
      });
      await rig.drive(1000, kmh: 72); // 20 m a second
      expect(times.length, greaterThan(3));
      for (var i = 1; i < times.length; i++) {
        expect(
          times[i].difference(times[i - 1]),
          greaterThanOrEqualTo(minTimeBetweenPhotos),
        );
      }
    });

    test('a fast stretch does not cause many photos after it', () async {
      await begin();
      await rig.drive(1000, kmh: 100);
      final before = photos();
      rig.stand(point: rig.onRoad);
      for (var i = 0; i < 60; i++) {
        rig.fix(point: rig.onRoad);
        await settle();
      }
      expect(photos() - before, lessThanOrEqualTo(1));
    });

    test('rough positions do not count', () async {
      await begin();
      await rig.drive(500, kmh: 25, accuracy: 26);
      expect(photos(), 0);
    });
  });

  group('no progress', () {
    test('5 minutes in traffic, with a shaking GPS: no photo (US-5)', () async {
      await begin();
      final random = Random(7);
      for (var i = 0; i < 300; i++) {
        rig.fix(
          point: LatLng(
            DriveRig.place.latitude + (random.nextDouble() - 0.5) * 0.0001,
            DriveRig.place.longitude + (random.nextDouble() - 0.5) * 0.0001,
          ),
        );
        await settle();
      }
      expect(photos(), 0);
      expect(drive.pauseReason, isNull); // standing is not a pause
    });

    test('one jump and back: no photo', () async {
      await begin();
      await rig.drive(20, kmh: 20);
      final far = LatLng(rig.onRoad.latitude + 0.01, rig.onRoad.longitude);
      rig.fix(point: far, speed: 5);
      await settle();
      rig.fix(point: rig.onRoad, speed: 5);
      await settle();
      expect(photos(), 0);
      // The drive goes on from where it was.
      await rig.drive(40, kmh: 20);
      expect(photos(), 1);
    });

    test('after a jump that stays, it measures from the new place', () async {
      await begin();
      const away = LatLng(32.75, 35.60);
      for (var i = 0; i < 5; i++) {
        rig.fix(point: away, speed: 5);
        await settle();
      }
      expect(photos(), 0);
      for (var i = 1; i <= 6; i++) {
        rig.fix(
          point: LatLng(away.latitude + i * 10 / 111195, away.longitude),
          speed: 10,
        );
        await settle();
      }
      expect(photos(), 1);
    });
  });

  group('paused', () {
    test('no signal, and on again when it is back', () async {
      await begin();
      await rig.drive(30, kmh: 25);
      rig.now = rig.now.add(const Duration(seconds: 10));
      expect(drive.pauseReason, CaptureBlock.noSignal);
      await rig.drive(120, kmh: 25);
      expect(drive.pauseReason, isNull);
      expect(photos(), inInclusiveRange(2, 3));
    });

    test('in the background: no camera, no positions, no photo; the way in '
        'between does not count', () async {
      await begin();
      await rig.drive(40, kmh: 25);
      expect(rig.screenOn, isTrue);
      drive.pause();
      expect(rig.screenOn, isFalse);
      expect(rig.camera.isOpen, isFalse);
      expect(rig.positions.isWatched, isFalse);
      expect(photos(), 0);
      await drive.resume();
      expect(rig.screenOn, isTrue);
      await rig.drive(40, kmh: 25);
      expect(photos(), 0);
      await rig.drive(20, kmh: 25);
      expect(photos(), 1);
    });

    test('the daily limit stops it', () async {
      await begin(maxPhotos: 3);
      await rig.drive(500, kmh: 25);
      expect(photos(), 3);
      expect(drive.pauseReason, CaptureBlock.dailyLimit);
    });

    test('a used-up AI quota stops it', () async {
      await begin();
      rig.ai.answers.add(
        const ClassificationUnavailable(UnavailableReason.quota),
      );
      await rig.drive(500, kmh: 25);
      expect(photos(), 1);
      expect(drive.pauseReason, CaptureBlock.aiQuota);
    });

    test('the end of the drive: nothing runs any more', () async {
      await begin();
      final other = DriveController(rig.services)..start();
      await settle();
      other.dispose();
      expect(rig.screenOn, isFalse);
      expect(rig.positions.isWatched, isFalse);
      expect(rig.camera.isOpen, isFalse);
    });
  });

  group('slow AI', () {
    test('keeps the newest photos, deletes the oldest and counts '
        'them', () async {
      await begin();
      rig.ai.hold = Completer();
      await rig.drive(50.0 * (maxWaitingPhotos + 3), kmh: 25);
      final taken = photos();
      expect(taken, greaterThan(maxWaitingPhotos));
      expect(rig.box.waitingCount, maxWaitingPhotos);
      expect(rig.box.skippedCount, taken - maxWaitingPhotos);
      rig.ai.hold!.complete();
      await settle();
      expect(rig.box.waitingCount, 0);
      expect(rig.box.findings, hasLength(maxWaitingPhotos));
    });

    test('a photo that the worker took is never deleted for this', () async {
      await begin();
      rig.ai.hold = Completer();
      rig.stand(point: rig.onRoad);
      await drive.capture();
      await rig.drive(50.0 * (maxWaitingPhotos + 3), kmh: 25);
      rig.ai.hold!.complete();
      await settle();
      expect(rig.box.findings.where((f) => !f.photo.isAutomatic), hasLength(1));
    });

    test('a new drive starts the counter again', () async {
      await begin();
      rig.ai.hold = Completer();
      await rig.drive(50.0 * (maxWaitingPhotos + 3), kmh: 25);
      expect(rig.box.skippedCount, greaterThan(0));
      final next = DriveController(rig.services)..start();
      addTearDown(next.dispose);
      await settle();
      expect(rig.box.skippedCount, 0);
    });
  });

  test('a photo that cannot be blurred is skipped quietly', () async {
    await begin();
    rig.processor.failNext = PhotoProcessingFailure.faceDetectionFailed;
    await rig.drive(110, kmh: 25);
    expect(photos(), 2);
    expect(drive.photosTaken, 1);
    expect(drive.lastPhotoFailed, isFalse);
    expect(rig.ai.asked, hasLength(1));
  });
}
