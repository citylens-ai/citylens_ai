import 'dart:typed_data';

import 'package:camera/camera.dart' show XFile;
import 'package:material_ui/material_ui.dart';

import '../data/app_services.dart';
import '../screens/after_photo_camera_screen.dart';

/// Takes the "after" photo of a task and returns the JPEG bytes to save,
/// or null when the user went back without a photo.
///
/// [original] is the photo of the first report, shown over the camera as a
/// "ghost" (FR-45); null when the issue has none or it did not load.
///
/// Throws PhotoProcessingException (lib/media/photo_processor.dart) when
/// the photo could not be processed; the user then takes it again.
typedef AfterPhotoTaker = Future<Uint8List?> Function(
  BuildContext context, {
  Uint8List? original,
});

/// The real [AfterPhotoTaker]: the camera screen, then the shared photo
/// processing of SF-2 (FR-23): faces blurred, EXIF removed, at most
/// 1280 px, about 300 KB. The processor also deletes the camera file.
Future<Uint8List?> takeAfterPhotoWithCamera(
  BuildContext context, {
  Uint8List? original,
}) async {
  // Read before the await: after it this context may be gone.
  final processor = AppServices.of(context).photoProcessor;
  final file = await Navigator.of(context).push<XFile>(
    MaterialPageRoute(
      builder: (context) => AfterPhotoCameraScreen(original: original),
    ),
  );
  if (file == null) return null;
  return processor.process(file.path);
}
