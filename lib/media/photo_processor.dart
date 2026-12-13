import 'dart:typed_data';

/// Turns a photo the camera just took into the only version that may be
/// saved or sent (FR-23, PRD section 11 "שמירת תמונות"):
/// upright, no metadata (EXIF/GPS removed), faces and license plates
/// blurred, long side at
/// most 1280 px, JPEG of about 300 KB and always below 900 KB.
///
/// Camera-agnostic: it takes a file path, so any feature can use it
/// (SF-2 resident report, SF-5 crew "after" photo, later drive mode).
/// Taking the photo (image_picker, camera) stays in the calling feature.
abstract class PhotoProcessor {
  /// Processes the photo at [inputPath] and returns the JPEG bytes.
  ///
  /// The input file is ALWAYS deleted, on success and on failure, so the
  /// original photo never stays on the phone.
  ///
  /// Fails closed: when anything goes wrong (for example face or plate
  /// detection fails) it throws a [PhotoProcessingException] and returns nothing, so
  /// an unblurred photo can never be saved or sent by mistake.
  Future<Uint8List> process(String inputPath);
}

/// Why processing failed. The UI shows "please take the photo again".
enum PhotoProcessingFailure {
  /// The file is missing or is not an image.
  unreadable,

  /// On-device face detection did not work, so we cannot blur.
  faceDetectionFailed,

  /// On-device text recognition (license plates) did not work, so we
  /// cannot blur.
  textDetectionFailed,

  /// Any other error (for example the photo could not be compressed).
  failed,
}

class PhotoProcessingException implements Exception {
  const PhotoProcessingException(this.failure, [this.cause]);

  final PhotoProcessingFailure failure;

  /// The original error, for logs only (never shown to the user).
  final Object? cause;

  @override
  String toString() => 'PhotoProcessingException($failure, $cause)';
}
