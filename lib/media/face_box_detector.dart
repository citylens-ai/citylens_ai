import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'image_ops.dart';

/// Finds faces in an image file. A small interface around ML Kit, so the
/// photo pipeline can be tested on a computer with a fake detector.
abstract class FaceBoxDetector {
  /// The face rectangles in pixels of the image at [imagePath].
  /// The image must be upright and without an EXIF orientation tag.
  Future<List<FaceBox>> detect(String imagePath);

  /// Frees native resources.
  Future<void> close();
}

/// [FaceBoxDetector] with Google ML Kit. Runs fully on the device: the
/// photo never leaves the phone for detection. Android and iOS only.
class MlKitFaceBoxDetector implements FaceBoxDetector {
  MlKitFaceBoxDetector()
    : _detector = FaceDetector(
        options: FaceDetectorOptions(
          // Accurate mode finds more faces, also turned away; we only call it
          // once per photo, so the extra time does not matter.
          performanceMode: FaceDetectorMode.accurate,
          // Faces as small as 5% of the image width (people further away).
          minFaceSize: 0.05,
        ),
      );

  final FaceDetector _detector;

  @override
  Future<List<FaceBox>> detect(String imagePath) async {
    final faces = await _detector.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return [
      for (final face in faces)
        FaceBox(
          face.boundingBox.left,
          face.boundingBox.top,
          face.boundingBox.width,
          face.boundingBox.height,
        ),
    ];
  }

  @override
  Future<void> close() => _detector.close();
}
