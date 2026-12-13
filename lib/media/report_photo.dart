import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

/// Opens the camera for the photo of a resident report (S-6, FR-4).
///
/// Returns the path of the photo file, or null when the resident closed
/// the camera without a photo. The file is the ORIGINAL photo: it must go
/// straight to the PhotoProcessor (blur, EXIF removal, compression), which
/// also deletes it (FR-23).
///
/// Throws [CameraAccessDeniedException] when the camera permission is
/// refused. Any other error means the camera could not be opened.
typedef ReportPhotoTaker = Future<String?> Function();

/// The camera permission was refused.
class CameraAccessDeniedException implements Exception {
  const CameraAccessDeniedException();
}

/// The real [ReportPhotoTaker]: the phone's own camera app, through
/// image_picker. Camera only, no gallery (team decision for SF-2): a fresh
/// photo is taken at the issue, so the device location matches it.
Future<String?> takeReportPhotoWithCamera() async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      // Smaller than the full camera size, so blurring is faster. The
      // processor makes it 1280 px at most anyway.
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 95,
    );
    return file?.path;
  } on PlatformException catch (e) {
    // image_picker's code on Android and iOS when the user refused.
    if (e.code == 'camera_access_denied') {
      throw const CameraAccessDeniedException();
    }
    rethrow;
  }
}
