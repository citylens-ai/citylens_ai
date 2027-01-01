// Geohash encoder (no package needed).
//
// A geohash turns a point into a short string. Points that are close to
// each other usually share a long common prefix, so Firestore can find
// nearby issues with a simple string range query (the 30 m merge, FR-9,
// and coverage cells, FR-37). Every character halves the area five times:
// precision 7 is a cell of about 153 x 153 m, precision 9 about 5 x 5 m.
//
// How it works: we keep a latitude range and a longitude range and halve
// them in turn (longitude first). Each halving gives one bit: 1 if the
// point is in the upper half, 0 if it is in the lower half. Every 5 bits
// become one base-32 character.

import 'dart:math';

/// The geohash alphabet (base 32 without a, i, l and o).
const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

/// Precision stored on issues: about 5 x 5 m.
const int issueGeohashPrecision = 9;

/// Returns the geohash of [lat], [lng] with [precision] characters.
///
/// Throws an [ArgumentError] when a coordinate is out of range or
/// [precision] is not between 1 and 12.
String encodeGeohash(
  double lat,
  double lng, {
  int precision = issueGeohashPrecision,
}) {
  if (lat.isNaN || lat < -90 || lat > 90) {
    throw ArgumentError.value(lat, 'lat', 'must be between -90 and 90');
  }
  if (lng.isNaN || lng < -180 || lng > 180) {
    throw ArgumentError.value(lng, 'lng', 'must be between -180 and 180');
  }
  if (precision < 1 || precision > 12) {
    throw ArgumentError.value(precision, 'precision', 'must be 1 to 12');
  }

  var latMin = -90.0, latMax = 90.0;
  var lngMin = -180.0, lngMax = 180.0;
  final hash = StringBuffer();
  var isLngBit = true; // bits alternate: longitude, latitude, longitude...
  var bitCount = 0;
  var charIndex = 0;

  while (hash.length < precision) {
    if (isLngBit) {
      final mid = (lngMin + lngMax) / 2;
      if (lng >= mid) {
        charIndex = charIndex * 2 + 1;
        lngMin = mid;
      } else {
        charIndex = charIndex * 2;
        lngMax = mid;
      }
    } else {
      final mid = (latMin + latMax) / 2;
      if (lat >= mid) {
        charIndex = charIndex * 2 + 1;
        latMin = mid;
      } else {
        charIndex = charIndex * 2;
        latMax = mid;
      }
    }
    isLngBit = !isLngBit;

    if (++bitCount == 5) {
      hash.write(_base32[charIndex]);
      bitCount = 0;
      charIndex = 0;
    }
  }
  return hash.toString();
}

/// Precision of the cells the merge works with (SF-9): about 129 x 153 m in
/// Israel, so 30 m never reaches further than the next cell.
const int mergeCellPrecision = 7;

// 7 characters are 35 bits: 18 for the longitude, 17 for the latitude.
const double _mergeCellLng = 360 / (1 << 18);
const double _mergeCellLat = 180 / (1 << 17);

/// The middle of the cell [hash] of [mergeCellPrecision] characters, and how
/// many degrees it is high and wide. Null when it is not such a cell.
({double lat, double lng, double height, double width})? cellOf(String hash) {
  if (hash.length != mergeCellPrecision) return null;
  // The same halving as in [encodeGeohash], the other way around: the bits
  // belong to the longitude and the latitude in turn.
  var east = 0, north = 0;
  var isLngBit = true;
  for (var i = 0; i < hash.length; i++) {
    final digit = _base32.indexOf(hash[i]);
    if (digit < 0) return null;
    for (var bit = 4; bit >= 0; bit--) {
      final value = digit >> bit & 1;
      if (isLngBit) {
        east = east << 1 | value;
      } else {
        north = north << 1 | value;
      }
      isLngBit = !isLngBit;
    }
  }
  return (
    lat: -90 + (north + 0.5) * _mergeCellLat,
    lng: -180 + (east + 0.5) * _mergeCellLng,
    height: _mergeCellLat,
    width: _mergeCellLng,
  );
}

/// The cell of the point and its 8 neighbours. Any point up to 30 m away is
/// in one of them.
Set<String> mergeCellsAround(double lat, double lng) => {
  for (final north in const [0, -1, 1])
    for (final east in const [0, -1, 1])
      _mergeCell(lat + north * _mergeCellLat, lng + east * _mergeCellLng),
};

/// The 1 to 4 cells that a circle of [meters] around the point touches.
/// [meters] must be smaller than half a cell.
Set<String> mergeCellsWithin(double lat, double lng, double meters) {
  const metersPerDegree = 6371000 * pi / 180;
  // One metre more, so that rounding never loses a cell.
  final dLat = (meters + 1) / metersPerDegree;
  final dLng = dLat / cos(lat * pi / 180);
  return {
    for (final north in [-dLat, dLat])
      for (final east in [-dLng, dLng]) _mergeCell(lat + north, lng + east),
  };
}

String _mergeCell(double lat, double lng) => encodeGeohash(
  lat.clamp(-90, 90),
  (lng + 180) % 360 - 180, // past 180 degrees east starts the west again
  precision: mergeCellPrecision,
);
