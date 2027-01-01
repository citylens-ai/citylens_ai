import 'package:latlong2/latlong.dart';

/// Where maps start when the device location is not known (for example the
/// resident refused the location permission, S-6).
///
/// TODO: set the real village centre. The pilot village is not chosen yet
/// (open question in CLAUDE.md). This is a TEMPORARY point in the Kinneret
/// Academic College area.
const LatLng villageCenter = LatLng(32.71, 35.56);

/// The council depot: where the daily route starts when the device location
/// is unknown or far from the village (PRD section 11, "חישוב סדר העצירות
/// במכשיר", step 1).
///
/// TODO: set the real depot together with the village (PRD open question
/// 15). TEMPORARY: the same point as [villageCenter].
const LatLng depot = villageCenter;

/// A device farther than this from [villageCenter] is not in the village
/// (for example an emulator in another country), so the route starts from
/// the [depot] instead (PRD 1.4).
const double maxStartDistanceKm = 20;

/// The area searched for sensitive places (FR-39): about 3 km around
/// [villageCenter] in every direction (south, west, north, east).
///
/// TODO: the real village bounds with PRD open question 15.
const ({double south, double west, double north, double east}) villageBounds = (
  south: 32.68,
  west: 35.524,
  north: 32.74,
  east: 35.596,
);
