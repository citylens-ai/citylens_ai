import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../models/photo.dart';
import '../screens/after_photo_camera_screen.dart';

/// Takes the "after" photo of a task and returns the JPEG bytes to save,
/// or null when the user went back without a photo.
///
/// [original] is the photo of the first report, shown over the camera as a
/// "ghost" (FR-45); null when the issue has none or it did not load.
typedef AfterPhotoTaker = Future<Uint8List?> Function(
  BuildContext context, {
  Uint8List? original,
});

/// The photo is too big for one Firestore document (PRD section 11).
class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException(this.bytes);

  final int bytes;

  @override
  String toString() => 'PhotoTooLargeException($bytes bytes)';
}

/// The real [AfterPhotoTaker]: the camera screen, then photo processing.
Future<Uint8List?> takeAfterPhotoWithCamera(
  BuildContext context, {
  Uint8List? original,
}) async {
  final file = await Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (context) => AfterPhotoCameraScreen(original: original),
    ),
  );
  if (file == null) return null;
  return processAfterPhoto(file);
}

/// Turns the captured file into the JPEG that is saved.
///
/// TEMPORARY until Ali's shared PhotoProcessor (lib/media/, SF-2 part 2a,
/// FR-23) is in main: it will blur faces, resize to 1280 px and compress.
/// Until then the camera's own JPEG is used as it is (the camera runs at a
/// medium resolution, so it stays small), and only our own test photos are
/// used (PRD R-3).
Future<Uint8List> processAfterPhoto(XFile file) async {
  final bytes = await file.readAsBytes();
  if (bytes.length >= Photo.maxBytes) {
    throw PhotoTooLargeException(bytes.length);
  }
  return bytes;
}
