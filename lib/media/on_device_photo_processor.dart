import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/photo.dart';
import 'face_box_detector.dart';
import 'image_ops.dart';
import 'photo_processor.dart';
import 'plate_detector.dart';
import 'plate_shape.dart';

/// [PhotoProcessor] that does everything on the device:
///
/// 1. Read the photo, turn it upright, shrink it to [blurLongSide] and remove
///    all metadata (background isolate).
/// 2. Write that upright copy to a private temp folder and find faces and
///    license plates with ML Kit (on the device, both at once). At the same
///    time look for yellow plates by their shape, for those ML Kit cannot read.
/// 3. Blur the faces and plates and compress to about 300 KB (background
///    isolate).
/// 4. Always delete the input photo and the temp copy.
///
/// `Isolate.run` runs a function on another thread and returns its result,
/// so heavy pixel work does not freeze the screen.
class OnDevicePhotoProcessor implements PhotoProcessor {
  OnDevicePhotoProcessor({
    FaceBoxDetector? faceDetector,
    PlateBoxDetector? plateDetector,
    this.tempRoot,
    this.blurLongSide = defaultBlurLongSide,
    this.savedLongSide = Photo.maxLongSide,
  }) : _faceDetector = faceDetector ?? MlKitFaceBoxDetector(),
       _plateDetector = plateDetector ?? MlKitPlateBoxDetector();

  final FaceBoxDetector _faceDetector;
  final PlateBoxDetector _plateDetector;

  /// Larger than the saved photo: a real plate that was found at 1920 px was
  /// missed at 1280 px, although a person could still read it (R-3).
  static const int defaultBlurLongSide = 1920;

  /// The size at which faces and plates are looked for and blurred.
  final int blurLongSide;

  /// The size of the result, when it is smaller than [blurLongSide].
  final int savedLongSide;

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

      final (blurSize, savedSize) = (blurLongSide, savedLongSide);
      final prepared = await Isolate.run(() => _prepare(original, blurSize));
      if (prepared == null) {
        throw const PhotoProcessingException(PhotoProcessingFailure.unreadable);
      }

      workDir = await (tempRoot ?? Directory.systemTemp).createTemp(
        'citylens_photo_',
      );
      final detectPath = '${workDir.path}${Platform.pathSeparator}upright.jpg';
      await File(detectPath).writeAsBytes(prepared.detectJpeg, flush: true);

      // All detectors at once on the same upright photo. Each one fails
      // closed: no blur, no photo. ignore() only stops an "unhandled error"
      // report for the plates while we still wait for the faces; awaiting
      // it below still throws.
      final facesFuture = _detect(
        () => _faceDetector.detect(detectPath),
        PhotoProcessingFailure.faceDetectionFailed,
      );
      final platesFuture = _detect(
        () => _plateDetector.detect(detectPath),
        PhotoProcessingFailure.textDetectionFailed,
      )..ignore();
      final image = prepared.image;
      final shapesFuture = _detect(
        () => _findShapes(image),
        PhotoProcessingFailure.failed,
      )..ignore();
      final faces = await facesFuture;
      final plates = [...await platesFuture, ...await shapesFuture];

      return await Isolate.run(
        () => _blurAndEncode(image, faces, plates, savedSize),
      );
    } on PhotoProcessingException {
      rethrow;
    } catch (e) {
      throw PhotoProcessingException(PhotoProcessingFailure.failed, e);
    } finally {
      await _deleteQuietly(File(inputPath));
      if (workDir != null) await _deleteQuietly(workDir);
    }
  }

  static Future<List<FaceBox>> _detect(
    Future<List<FaceBox>> Function() detect,
    PhotoProcessingFailure failure,
  ) async {
    try {
      return await detect();
    } catch (e) {
      throw PhotoProcessingException(failure, e);
    }
  }

  /// Frees the native detectors.
  Future<void> close() async {
    await _faceDetector.close();
    await _plateDetector.close();
  }
}

// Top-level functions: Isolate.run must not capture `this` (the detector is
// native and cannot move to another isolate).

({img.Image image, Uint8List detectJpeg})? _prepare(
  Uint8List bytes,
  int maxLongSide,
) {
  final image = prepareImage(bytes, maxLongSide: maxLongSide);
  if (image == null) return null;
  // High quality copy for face detection only; it is deleted afterwards.
  return (image: image, detectJpeg: img.encodeJpg(image, quality: 95));
}

Future<List<FaceBox>> _findShapes(img.Image image) =>
    Isolate.run(() => findYellowPlates(image));

Uint8List _blurAndEncode(
  img.Image image,
  List<FaceBox> faces,
  List<FaceBox> plates,
  int savedLongSide,
) {
  blurFaces(image, faces);
  blurPlates(image, plates);
  // Smaller only after the blur.
  return encodeWithinBudget(shrinkTo(image, savedLongSide));
}

Future<void> _deleteQuietly(FileSystemEntity entity) async {
  try {
    if (await entity.exists()) await entity.delete(recursive: true);
  } on FileSystemException {
    // Nothing more we can do; the OS cleans its temp folder later.
  }
}
