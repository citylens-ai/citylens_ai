import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:latlong2/latlong.dart';

/// When and where a photo was taken, from its EXIF part. Null when the photo
/// does not say, or says something impossible.
typedef PhotoMetadata = ({DateTime? takenAt, LatLng? point});

const PhotoMetadata noPhotoMetadata = (takenAt: null, point: null);

/// Reads the date and the place of a photo from the gallery (FR-73).
///
/// Call it BEFORE the PhotoProcessor, which removes all metadata. The result
/// stays on the phone: the place is only where the map starts, and the date
/// only decides whether to ask "is it still there?".
PhotoMetadata readPhotoMetadata(Uint8List bytes) {
  final img.ExifData? exif;
  try {
    exif = img.decodeJpgExif(bytes);
  } catch (_) {
    return noPhotoMetadata; // damaged: the same as a photo without metadata
  }
  if (exif == null) return noPhotoMetadata;
  return (
    takenAt: _tryRead(() => _parseDate(exif!.exifIfd['DateTimeOriginal'])),
    point: _tryRead(() => _point(exif!.gpsIfd)),
  );
}

T? _tryRead<T>(T? Function() read) {
  try {
    return read();
  } catch (_) {
    return null;
  }
}

/// "2026:12:31 08:15:00", in the local time of the phone that took it.
DateTime? _parseDate(img.IfdValue? value) {
  final match = RegExp(r'^(\d{4}):(\d\d):(\d\d) (\d\d):(\d\d):(\d\d)')
      .firstMatch(value?.toString() ?? '');
  if (match == null) return null;
  final [year, month, day, hour, minute, second] = [
    for (var i = 1; i <= 6; i++) int.parse(match.group(i)!),
  ];
  final date = DateTime(year, month, day, hour, minute, second);
  // "0000:00:00" and the like: DateTime would turn it into another date.
  final isReal = date.year == year && date.month == month && date.day == day;
  return isReal ? date : null;
}

LatLng? _point(img.IfdDirectory gps) {
  final latitude = gps.gpsLatitude, longitude = gps.gpsLongitude;
  if (latitude == null || longitude == null) return null;
  if (!latitude.isFinite || !longitude.isFinite) return null;
  if (latitude.abs() > 90 || longitude.abs() > 180) return null;
  // Some phones write 0, 0 when they do not know the place.
  if (latitude == 0 && longitude == 0) return null;
  return LatLng(
    gps.gpsLatitudeRef == 'S' ? -latitude.abs() : latitude,
    gps.gpsLongitudeRef == 'W' ? -longitude.abs() : longitude,
  );
}
