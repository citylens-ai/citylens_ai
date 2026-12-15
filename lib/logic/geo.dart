import 'dart:math';

import 'package:latlong2/latlong.dart';

/// Air distance between two points in metres (Haversine formula).
double haversineMeters(LatLng a, LatLng b) {
  const earthRadiusMeters = 6371000.0;
  double rad(double degrees) => degrees * pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(rad(a.latitude)) * cos(rad(b.latitude)) * pow(sin(dLng / 2), 2);
  return 2 * earthRadiusMeters * asin(min(1.0, sqrt(h)));
}
