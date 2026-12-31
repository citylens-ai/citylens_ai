import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

enum DriveCameraProblem { noPermission, failed }

class DriveCameraException implements Exception {
  const DriveCameraException(this.problem, [this.cause]);

  final DriveCameraProblem problem;
  final Object? cause;

  @override
  String toString() => 'DriveCameraException($problem, $cause)';
}

/// The camera of S-3. It stays open during the drive, so a photo is taken at
/// once. Behind an interface, so tests need no camera.
abstract class DriveCamera {
  /// Throws a [DriveCameraException].
  Future<void> open();

  /// The camera belongs to the whole phone: release it when the app is not in
  /// front.
  Future<void> close();

  /// Takes a photo and returns its path. The file is the ORIGINAL: it must go
  /// straight to the PhotoProcessor, which also deletes it (FR-23).
  Future<String> takePhoto();

  /// What the camera sees. Only between [open] and [close].
  Widget preview();
}

class PhoneDriveCamera implements DriveCamera {
  CameraController? _controller;

  @override
  Future<void> open() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('noCamera', null);
      final controller = CameraController(
        cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        ),
        // 1920 x 1080: enough to find a plate before the photo gets smaller.
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      try {
        await controller.initialize();
        // A flash would blind other drivers.
        await controller.setFlashMode(FlashMode.off);
      } catch (_) {
        await controller.dispose();
        rethrow;
      }
      _controller = controller;
    } on CameraException catch (e) {
      throw DriveCameraException(
        e.code.startsWith('CameraAccess')
            ? DriveCameraProblem.noPermission
            : DriveCameraProblem.failed,
        e,
      );
    }
  }

  @override
  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
  }

  @override
  Future<String> takePhoto() async {
    final controller = _controller;
    if (controller == null) {
      throw const DriveCameraException(DriveCameraProblem.failed);
    }
    try {
      return (await controller.takePicture()).path;
    } on CameraException catch (e) {
      throw DriveCameraException(DriveCameraProblem.failed, e);
    }
  }

  @override
  Widget preview() => switch (_controller) {
    final controller? => CameraPreview(controller),
    null => const SizedBox(),
  };
}
