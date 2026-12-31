import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:latlong2/latlong.dart';

import '../../media/leftover_photos.dart';
import '../../media/photo_metadata.dart';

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
/// image_picker.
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

/// A photo from the gallery. [path] is a copy, never the photo in the gallery
/// itself; like a camera photo it must go straight to the PhotoProcessor.
class PickedPhoto {
  const PickedPhoto(this.path, {this.takenAt, this.point});

  final String path;

  /// When and where it was taken, if the photo says so.
  final DateTime? takenAt;
  final LatLng? point;
}

/// Lets the resident choose one photo (FR-73). Null: closed without a choice.
typedef ReportPhotoPicker = Future<PickedPhoto?> Function();

/// The real [ReportPhotoPicker]: the photo picker of the system. The app sees
/// only the chosen photo and asks for no storage permission.
///
/// Android removes the place from the photos it gives this way, so [point] is
/// usually null, and the phone's location is used instead.
Future<PickedPhoto?> pickReportPhotoFromGallery() async {
  if (ImagePickerPlatform.instance case final ImagePickerAndroid android) {
    android.useAndroidPhotoPicker = true;
  }
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    // Like the camera. Making it smaller also turns HEIC into JPEG, and the
    // date is copied into the smaller file.
    maxWidth: 1920,
    maxHeight: 1920,
    imageQuality: 95,
    // iOS: without this it asks for the whole photo library.
    requestFullMetadata: false,
  );
  if (file == null) return null;
  final metadata = readPhotoMetadata(await File(file.path).readAsBytes());
  await deletePickedOriginals(file.path);
  return PickedPhoto(
    file.path,
    takenAt: metadata.takenAt,
    point: metadata.point,
  );
}
