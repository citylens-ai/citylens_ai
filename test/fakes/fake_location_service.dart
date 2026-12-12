import 'dart:async';

import 'package:citylens_ai/location/location_service.dart';
import 'package:latlong2/latlong.dart';

/// [LocationService] for tests: returns [location], or throws [failure].
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.location = const DeviceLocation(
      LatLng(32.7101, 35.5602),
      accuracyMeters: 8,
    ),
    this.failure,
  });

  /// What [currentLocation] returns when [failure] is null.
  DeviceLocation location;

  /// When set, [currentLocation] throws a [LocationException] with it.
  LocationFailure? failure;

  /// When set, [currentLocation] waits for it (to test a "locating..." state).
  Completer<void>? hold;

  int calls = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<DeviceLocation> currentLocation({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    calls++;
    await hold?.future;
    final failure = this.failure;
    if (failure != null) throw LocationException(failure);
    return location;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }
}
