import 'package:latlong2/latlong.dart';

/// Where maps start when the device location is not known (for example the
/// resident refused the location permission, S-6).
///
/// TODO: set the real village centre. The pilot village is not chosen yet
/// (open question in CLAUDE.md). This is a TEMPORARY point in the Kinneret
/// Academic College area.
const LatLng villageCenter = LatLng(32.71, 35.56);
