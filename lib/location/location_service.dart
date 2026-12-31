import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// A location from the device's GPS.
class DeviceLocation {
  const DeviceLocation(this.point, {required this.accuracyMeters});

  /// Above this, S-6 asks the resident to check the pin on the map.
  static const double goodAccuracyMeters = 50;

  final LatLng point;

  /// Estimated error radius in metres (smaller is better).
  final double accuracyMeters;

  bool get isAccurate => accuracyMeters <= goodAccuracyMeters;
}

/// Why there is no location. In every case the resident picks the
/// location on the map instead (SF-2, US-1).
enum LocationFailure {
  /// Location (GPS) is turned off in the phone settings.
  serviceDisabled,

  /// The resident refused the permission this time.
  permissionDenied,

  /// Refused with "don't ask again": only the phone settings can change it.
  permissionDeniedForever,

  /// No position within the time limit (for example indoors).
  timeout,

  /// Any other problem.
  unavailable,
}

class LocationException implements Exception {
  const LocationException(this.failure, [this.cause]);

  final LocationFailure failure;
  final Object? cause;

  @override
  String toString() => 'LocationException($failure, $cause)';
}

/// The device location. Used only on the device for the report location;
/// nothing else about the resident's location is stored or sent.
abstract class LocationService {
  /// Asks for the permission if needed, then returns the current location.
  /// Throws a [LocationException] when there is no location.
  Future<DeviceLocation> currentLocation({
    Duration timeLimit = const Duration(seconds: 8),
  });

  /// Opens this app's page in the phone settings (permission refused for
  /// good). Returns false when it could not be opened.
  Future<bool> openAppSettings();

  /// Opens the phone's location settings (location turned off).
  Future<bool> openLocationSettings();
}

/// Asks for the permission if needed. Throws a [LocationException] when the
/// location is off or not allowed.
Future<void> ensureLocationAllowed() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationException(LocationFailure.serviceDisabled);
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    // Shows the system dialog ("Allow while using the app").
    permission = await Geolocator.requestPermission();
  }
  switch (permission) {
    case LocationPermission.denied:
      throw const LocationException(LocationFailure.permissionDenied);
    case LocationPermission.deniedForever:
      throw const LocationException(LocationFailure.permissionDeniedForever);
    case LocationPermission.unableToDetermine:
      throw const LocationException(LocationFailure.unavailable);
    case LocationPermission.whileInUse:
    case LocationPermission.always:
      break;
  }
}

/// [LocationService] with the geolocator package (Android and iOS).
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<DeviceLocation> currentLocation({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    await ensureLocationAllowed();
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
      return DeviceLocation(
        LatLng(position.latitude, position.longitude),
        accuracyMeters: position.accuracy,
      );
    } on TimeoutException catch (e) {
      throw LocationException(LocationFailure.timeout, e);
    } catch (e) {
      throw LocationException(LocationFailure.unavailable, e);
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
