/// The kinds of sensitive places (PRD, SensitivePlace entity, FR-39):
/// school, kindergarten, clinic or hospital, place of worship.
enum SensitivePlaceType {
  school,
  kindergarten,
  clinicOrHospital,
  placeOfWorship,
}

/// A sensitive place from OpenStreetMap (FR-39). Public data. In Sprint 01
/// it is cached on the device only, never saved in Firestore.
class SensitivePlace {
  const SensitivePlace({
    required this.id,
    required this.type,
    required this.lat,
    required this.lng,
    this.name,
  });

  /// The OpenStreetMap id, for example "way/123".
  final String id;
  final SensitivePlaceType type;
  final double lat;
  final double lng;
  final String? name;
}
