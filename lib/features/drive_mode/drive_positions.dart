import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../location/location_service.dart';
import 'drive_motion.dart';

/// The positions of the phone during a drive. They stay on the phone: only
/// the place of an approved finding is saved.
abstract class DrivePositions {
  /// Asks for the permission if needed, then sends about one position a
  /// second until the listener cancels. Ends with a [LocationException] when
  /// the location cannot be used.
  Stream<GpsFix> watch();
}

class GeolocatorDrivePositions implements DrivePositions {
  const GeolocatorDrivePositions();

  static const _second = Duration(seconds: 1);

  @override
  Stream<GpsFix> watch() async* {
    await ensureLocationAllowed();
    // An error of the stream passes through "yield*", so a try/catch around it
    // would never see it.
    yield* Geolocator.getPositionStream(
          locationSettings: defaultTargetPlatform == TargetPlatform.android
              ? AndroidSettings(
                  accuracy: LocationAccuracy.best,
                  intervalDuration: _second,
                )
              : const LocationSettings(accuracy: LocationAccuracy.best),
        )
        .handleError((Object e) => throw _problem(e))
        .map(
          (position) => GpsFix(
            point: LatLng(position.latitude, position.longitude),
            accuracyMeters: position.accuracy,
            time: DateTime.now(),
            speed: _knownSpeed(position),
          ),
        );
  }

  static LocationException _problem(Object e) => LocationException(switch (e) {
    LocationServiceDisabledException() => LocationFailure.serviceDisabled,
    PermissionDeniedException() => LocationFailure.permissionDenied,
    _ => LocationFailure.unavailable,
  }, e);

  /// The plugin says 0 (Android) or a negative number (iOS) when the phone
  /// does not know the speed. A real 0 comes with an accuracy.
  static double? _knownSpeed(Position position) =>
      position.speed < 0 || (position.speed == 0 && position.speedAccuracy <= 0)
      ? null
      : position.speed;
}
