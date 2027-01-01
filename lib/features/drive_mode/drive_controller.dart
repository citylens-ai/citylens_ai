import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Widget;

import '../../location/location_service.dart';
import '../../media/photo_processor.dart';
import '../coverage/drive_coverage.dart';
import 'drive_camera.dart';
import 'drive_finding.dart';
import 'drive_motion.dart';
import 'drive_progress.dart';
import 'drive_services.dart';

/// Why "Capture now" does not work at the moment.
enum CaptureBlock {
  cameraOpening,
  cameraProblem,
  noSignal,
  moving,
  takingPhoto,
  waitingForAi,
  dailyLimit,
  aiQuota,
}

/// The logic of S-3: the camera, the positions, and taking a photo.
class DriveController extends ChangeNotifier {
  DriveController(this.services) : _camera = services.newCamera();

  final DriveServices services;
  final DriveCamera _camera;
  final MotionDetector _motion = MotionDetector();
  final DriveProgress _progress = DriveProgress();
  late final DriveCoverage? _coverage = switch (services.coverage) {
    final repository? => DriveCoverage(repository, clock: services.clock),
    null => null,
  };

  StreamSubscription<GpsFix>? _positions;
  Timer? _tick;
  Future<void>? _opening;
  bool _cameraOpen = false;
  bool _inFront = true;
  bool _taking = false;
  bool _disposed = false;

  DriveCameraProblem? cameraProblem;
  LocationFailure? locationProblem;

  /// The last photo could not be blurred, so it was not used (FR-23).
  bool lastPhotoFailed = false;

  int _taken = 0;

  /// Photos of this drive.
  int get photosTaken => _taken;

  DriveMotion get motion => _motion.at(services.clock());

  /// The preview, only when the camera is open and the vehicle stands: a
  /// moving picture would take the driver's eyes off the road (R-9).
  Widget? get preview =>
      _cameraOpen && motion == DriveMotion.standing ? _camera.preview() : null;

  CaptureBlock? get block {
    final box = services.findings;
    if (box.quotaUsedUp) return CaptureBlock.aiQuota;
    if (services.dailyLimit.isReached) return CaptureBlock.dailyLimit;
    if (cameraProblem != null) return CaptureBlock.cameraProblem;
    if (_taking) return CaptureBlock.takingPhoto;
    switch (motion) {
      case DriveMotion.noSignal:
        return CaptureBlock.noSignal;
      case DriveMotion.moving:
        return CaptureBlock.moving;
      case DriveMotion.standing:
    }
    if (!_cameraOpen) return CaptureBlock.cameraOpening;
    if (box.isFull) return CaptureBlock.waitingForAi;
    return null;
  }

  void start() {
    services.findings.addListener(_changed);
    // A new drive asks the AI again, also after "no quota left". Not at once:
    // S-2 listens too, and the screens are being built now.
    scheduleMicrotask(services.findings.onDriveStarted);
    services.keepScreenOn(true);
    services.dailyLimit.load().then((_) => _changed());
    // The signal can be lost without any event.
    _tick = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (tick.tick % 5 == 0) _watchAgainIfOff();
      _changed();
    });
    _watchPositions();
    _openCamera();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// The driver does not touch the phone, so the drive goes on by itself when
  /// the location is back. Not without a permission: that would ask again and
  /// again.
  void _watchAgainIfOff() {
    if (_inFront &&
        (locationProblem == LocationFailure.serviceDisabled ||
            locationProblem == LocationFailure.unavailable)) {
      _watchPositions(keepProblem: true);
    }
  }

  void _watchPositions({bool keepProblem = false}) {
    _positions?.cancel();
    if (!keepProblem) locationProblem = null;
    _positions = services.positions.watch().listen(
      (fix) {
        locationProblem = null;
        _motion.add(fix);
        final passed = _progress.add(fix);
        // Only while photos are taken: else nobody looked at the road.
        if (pauseReason == null) _coverage?.passed(passed);
        _captureIfDue();
        _changed();
      },
      onError: (Object e) {
        locationProblem = e is LocationException
            ? e.failure
            : LocationFailure.unavailable;
        debugPrint('No positions for the drive: $e');
        _changed();
      },
    );
  }

  /// At most once at a time: the permission dialog also pauses and resumes
  /// the app.
  Future<void> _openCamera() =>
      _opening ??= _open().whenComplete(() => _opening = null);

  Future<void> _open() async {
    cameraProblem = null;
    _changed();
    try {
      await _camera.open();
      // Closed in the meantime, or in the background now.
      if (_disposed || !_inFront) {
        await _camera.close();
      } else {
        _cameraOpen = true;
      }
    } on DriveCameraException catch (e) {
      debugPrint('The camera of the drive did not open: $e');
      cameraProblem = e.problem;
    }
    _changed();
  }

  /// The app is not in front any more: no photos and no positions (R-4).
  void pause() {
    _inFront = false;
    services.keepScreenOn(false);
    _positions?.cancel();
    _positions = null;
    _progress.restart();
    _coverage?.save();
    if (!_cameraOpen) return;
    _cameraOpen = false;
    _camera.close();
    _changed();
  }

  /// The app is in front again, maybe back from the phone settings.
  Future<void> resume() async {
    _inFront = true;
    services.keepScreenOn(true);
    if (_positions == null || locationProblem != null) _watchPositions();
    await _opening;
    if (!_cameraOpen && _inFront && !_disposed) await _openCamera();
  }

  void tryAgain() {
    if (locationProblem != null) _watchPositions();
    if (!_cameraOpen) _openCamera();
  }

  /// Why no automatic photos are taken now, or null while they are (FR-15).
  CaptureBlock? get pauseReason => switch (block) {
    // Between two photos, or the oldest waiting photo makes room.
    CaptureBlock.moving ||
    CaptureBlock.takingPhoto ||
    CaptureBlock.waitingForAi =>
      _cameraOpen ? null : CaptureBlock.cameraOpening,
    final other => other,
  };

  void _captureIfDue() {
    final now = services.clock();
    if (_taking || pauseReason != null || !_progress.isDue(now)) return;
    _progress.photoTaken(now);
    unawaited(_take(isAutomatic: true));
  }

  /// "Capture now" (FR-16).
  Future<void> capture() async {
    if (block == null) await _take(isAutomatic: false);
  }

  /// Takes a photo and blurs it. The AI looks at it in the background.
  Future<void> _take({required bool isAutomatic}) async {
    final box = services.findings;
    final owner = box.owner;
    final fix = _motion.last;
    _taking = true;
    lastPhotoFailed = false;
    _changed();
    try {
      final path = await _camera.takePhoto();
      final takenAt = services.clock();
      // Always, also when the drive just ended: it deletes the original.
      final jpeg = await services.photoProcessor.process(path);
      if (box.owner != owner) return; // another user now
      _taken++;
      unawaited(services.dailyLimit.countPhoto());
      box.add(
        DrivePhoto(
          jpeg: jpeg,
          takenAt: takenAt,
          point: fix?.point,
          accuracyMeters: fix?.accuracyMeters,
          isAutomatic: isAutomatic,
        ),
      );
    } on PhotoProcessingException catch (e) {
      debugPrint('A drive photo was not used: $e');
      // Nobody has to do anything about an automatic one.
      lastPhotoFailed = !isAutomatic;
    } on DriveCameraException catch (e) {
      debugPrint('A drive photo was not taken: $e');
      lastPhotoFailed = !isAutomatic;
    } finally {
      _taking = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    services.keepScreenOn(false);
    _tick?.cancel();
    _positions?.cancel();
    _coverage?.save();
    services.findings.removeListener(_changed);
    if (_cameraOpen) _camera.close();
    super.dispose();
  }
}
