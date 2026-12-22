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
