import 'dart:async';
import 'dart:io' show FileSystemException;
import 'dart:math' show min;

import 'package:citylens_ai/features/drive_mode/daily_photo_limit.dart';
import 'package:citylens_ai/features/drive_mode/drive_camera.dart';
import 'package:citylens_ai/features/drive_mode/drive_config.dart';
import 'package:citylens_ai/features/drive_mode/drive_motion.dart';
import 'package:citylens_ai/features/drive_mode/drive_positions.dart';
import 'package:citylens_ai/features/drive_mode/drive_services.dart';
import 'package:citylens_ai/features/drive_mode/drive_store.dart';
import 'package:citylens_ai/features/drive_mode/findings_box.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/classification_service.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../fake_issue_repository.dart';
import '../fake_report_repository.dart';
import 'fake_coverage_repository.dart';
import 'fake_photo_processor.dart';

class FakeDriveCamera implements DriveCamera {
  int opened = 0;
  int closed = 0;
  int photos = 0;
  bool isOpen = false;

  /// When set, [open] throws it.
  DriveCameraProblem? problem;

  /// When set, [open] waits for it (a permission dialog).
  Completer<void>? hold;

  @override
  Future<void> open() async {
    opened++;
    await hold?.future;
    if (problem case final problem?) throw DriveCameraException(problem);
    isOpen = true;
  }

  @override
  Future<void> close() async {
    closed++;
    isOpen = false;
  }

  @override
  Future<String> takePhoto() async {
    if (!isOpen) throw const DriveCameraException(DriveCameraProblem.failed);
    return 'no-such-folder/CAP${++photos}.jpg';
  }

  @override
  Widget preview() => const SizedBox.expand(key: Key('preview'));
}

class FakeDrivePositions implements DrivePositions {
  StreamController<GpsFix>? _stream;
  int watched = 0;

  bool get isWatched => _stream?.hasListener ?? false;

  @override
  Stream<GpsFix> watch() {
    watched++;
    return (_stream = StreamController(sync: true)).stream;
  }

  void send(GpsFix fix) => _stream!.add(fix);
  void fail(Object error) => _stream!.addError(error);
}

/// Real file contents, in memory.
class FakeDriveStore implements DriveStore {
  final Map<String, Map<String, Uint8List>> files = {};
  bool isFull = false;

  int countOf(String owner) => files[owner]?.length ?? 0;

  @override
  Future<void> save(String owner, KeptPhoto kept) async {
    if (isFull) throw const FileSystemException('No space left');
    (files[owner] ??= {})[kept.photo.ids!.reportId] = encodeKeptPhoto(kept);
  }

  @override
  Future<void> delete(String owner, String id) async =>
      files[owner]?.remove(id);

  @override
  Future<List<KeptPhoto>> load(String owner) async => [
    for (final bytes in files[owner]?.values ?? const <Uint8List>[])
      decodeKeptPhoto(bytes),
  ];

  @override
  Future<void> deleteOthers(String? owner) async =>
      files.removeWhere((key, _) => key != owner);
}

/// Answers from [answers] in order, then [FakeDriveClassifier.pothole].
class FakeDriveClassifier implements ClassificationService {
  static ClassificationSuggestion finding({
    IssueType type = IssueType.pothole,
    double confidence = 0.9,
    int severity = 3,
  }) => ClassificationSuggestion(
    type: type,
    severity: severity,
    confidence: confidence,
    descriptionHe: 'he: ${type.code}',
    descriptionAr: 'ar: ${type.code}',
    descriptionEn: 'en: ${type.code}',
  );

  final List<ClassificationOutcome> answers = [];
  final List<Uint8List> asked = [];
  Completer<void>? hold;

  @override
  Future<ClassificationOutcome> classify(Uint8List jpeg) async {
    asked.add(jpeg);
    await hold?.future;
    return answers.isEmpty ? finding() : answers.removeAt(0);
  }
}

/// Everything drive mode needs, without a phone. The time stands still until
/// [stand] or [move] sends positions.
class DriveRig {
  DriveRig({int maxPhotos = maxPhotosPerDay, FakeIssueRepository? issues})
    : issues = issues ?? FakeIssueRepository() {
    limit = DailyPhotoLimit(max: maxPhotos, clock: () => now);
    reports = FakeReportRepository(issues: this.issues);
    box = newBox()..onUserChanged('crew');
  }

  /// The files on the phone. They stay when the app is closed.
  final FakeDriveStore store = FakeDriveStore();

  /// The app after it was closed and opened again.
  FindingsBox newBox() => FindingsBox(
    classifier: ai,
    reports: reports,
    store: store,
    clock: () => now,
  );

  static const place = LatLng(32.7101, 35.5602);

  DateTime now = DateTime(2027, 1, 3, 8);
  final FakeIssueRepository issues;
  late final FakeReportRepository reports;
  final FakeDriveCamera camera = FakeDriveCamera();
  final FakeDrivePositions positions = FakeDrivePositions();
  final FakePhotoProcessor processor = FakePhotoProcessor();
  final FakeDriveClassifier ai = FakeDriveClassifier();
  final FakeCoverageRepository coverage = FakeCoverageRepository();
  bool screenOn = false;
  late final DailyPhotoLimit limit;
  late final FindingsBox box;

  late final DriveServices services = DriveServices(
    newCamera: () => camera,
    positions: positions,
    photoProcessor: processor,
    dailyLimit: limit,
    findings: box,
    coverage: coverage,
    clock: () => now,
    keepScreenOn: (on) async => screenOn = on,
  );

  void fix({
    LatLng point = place,
    double? speed = 0,
    double accuracy = 6,
    int afterSeconds = 1,
  }) {
    now = now.add(Duration(seconds: afterSeconds));
    positions.send(
      GpsFix(point: point, accuracyMeters: accuracy, time: now, speed: speed),
    );
  }

  /// Four seconds at the same place.
  void stand({LatLng point = place, double accuracy = 6}) {
    for (var i = 0; i < 4; i++) {
      fix(point: point, accuracy: accuracy);
    }
  }

  void move() => fix(speed: 10);

  /// Where the vehicle is on a straight road to the north, in metres.
  double _road = 0;

  LatLng get onRoad => LatLng(place.latitude + _road / 111195, place.longitude);

  /// Drives [meters] at [kmh], with one position every second. After each one
  /// everything that waits can finish, unless a test holds it.
  Future<void> drive(
    double meters, {
    double kmh = 36,
    double accuracy = 5,
  }) async {
    final end = _road + meters;
    while (_road < end - 0.01) {
      _road = min(end, _road + kmh / 3.6);
      fix(point: onRoad, speed: kmh / 3.6, accuracy: accuracy);
      await Future<void>.delayed(Duration.zero);
    }
  }
}
