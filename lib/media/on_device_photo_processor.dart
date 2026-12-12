import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'face_box_detector.dart';
import 'image_ops.dart';
import 'photo_processor.dart';

/// [PhotoProcessor] that does everything on the device:
///
/// 1. Read the photo, turn it upright, shrink it to 1280 px and remove all
///    metadata (background isolate).
/// 2. Write that upright copy to a private temp folder and find faces with
///    ML Kit (on the device).
/// 3. Blur the faces and compress to about 300 KB (background isolate).
/// 4. Always delete the input photo and the temp copy.
///
/// `Isolate.run` runs a function on another thread and returns its result,
/// so heavy pixel work does not freeze the screen.
class OnDevicePhotoProcessor implements PhotoProcessor {
  OnDevicePhotoProcessor({FaceBoxDetector? faceDetector, this.tempRoot})
    : _faceDetector = faceDetector ?? MlKitFaceBoxDetector();

  final FaceBoxDetector _faceDetector;

  /// Where the temp folder is made (default: the system temp folder).
  final Directory? tempRoot;

  @override
  Future<Uint8List> process(String inputPath) async {
    Directory? workDir;
    try {
      final Uint8List original;
      try {
        original = await File(inputPath).readAsBytes();
      } on FileSystemException catch (e) {
        throw PhotoProcessingException(PhotoProcessingFailure.unreadable, e);
      }

      final prepared = await Isolate.run(() => _prepare(original));
      if (prepared == null) {
        throw const PhotoProcessingException(PhotoProcessingFailure.unreadable);
      }

      workDir = await (tempRoot ?? Directory.systemTemp).createTemp(
        'citylens_photo_',
      );
      final detectPath = '${workDir.path}${Platform.pathSeparator}upright.jpg';
      await File(detectPath).writeAsBytes(prepared.detectJpeg, flush: true);

      final List<FaceBox> faces;
      try {
        faces = await _faceDetector.detect(detectPath);
      } catch (e) {
        throw PhotoProcessingException(
          PhotoProcessingFailure.faceDetectionFailed,
          e,
        );
      }

      final image = prepared.image;
      return await Isolate.run(() => _blurAndEncode(image, faces));
    } on PhotoProcessingException {
      rethrow;
    } catch (e) {
      throw PhotoProcessingException(PhotoProcessingFailure.failed, e);
    } finally {
      await _deleteQuietly(File(inputPath));
      if (workDir != null) await _deleteQuietly(workDir);
    }
  }

  /// Frees the native face detector.
  Future<void> close() => _faceDetector.close();
}

// Top-level functions: Isolate.run must not capture `this` (the detector is
// native and cannot move to another isolate).

({img.Image image, Uint8List detectJpeg})? _prepare(Uint8List bytes) {
  final image = prepareImage(bytes);
  if (image == null) return null;
  // High quality copy for face detection only; it is deleted afterwards.
  return (image: image, detectJpeg: img.encodeJpg(image, quality: 95));
}

Uint8List _blurAndEncode(img.Image image, List<FaceBox> faces) {
  blurFaces(image, faces);
  return encodeWithinBudget(image);
}

Future<void> _deleteQuietly(FileSystemEntity entity) async {
  try {
    if (await entity.exists()) await entity.delete(recursive: true);
  } on FileSystemException {
    // Nothing more we can do; the OS cleans its temp folder later.
  }
}
