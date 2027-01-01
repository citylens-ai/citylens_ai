/// Closed list of issue types (PRD, FR-5).
///
/// [code] is the value stored in Firestore and used in the AI JSON
/// (PRD section 11), for example `broken_light`. The Dart names stay
/// lowerCamelCase, as the Dart style guide asks.
enum IssueType {
  pothole('pothole'),
  brokenLight('broken_light'),
  waste('waste'),
  brokenSidewalk('broken_sidewalk'),
  other('other');

  const IssueType(this.code);

  final String code;

  /// The type for a stored [code], or null when the code is unknown.
  static IssueType? fromCode(Object? code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// Issue lifecycle: received -> planned -> fixed.
/// [code] is the value stored in Firestore.
enum IssueStatus {
  received('received'),
  planned('planned'),
  fixed('fixed');

  const IssueStatus(this.code);

  final String code;

  /// The status for a stored [code], or null when the code is unknown.
  static IssueStatus? fromCode(Object? code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    return null;
  }
}

/// An open problem in the village that the crew has to handle.
///
/// The fields follow the Issue entity in the PRD data model (section 11,
/// figure 7). Issue documents are readable by residents (FR-33), so an issue
/// never holds personal data: no user id, no resident text, no closer name.
class Issue {
  const Issue({
    required this.id,
    required this.type,
    required this.severity,
    required this.status,
    required this.lat,
    required this.lng,
    required this.geohash,
    required this.priorityScore,
    required this.reportersCount,
    required this.createdAt,
    required this.descriptionHe,
    required this.descriptionAr,
    this.descriptionEn,
    this.isUrgent = false,
    this.photoId,
    this.classificationPending = false,
    this.nearSensitivePlace = false,
    this.rainTomorrow = false,
    this.closedAt,
    this.verificationResult,
    this.verificationConfidence,
    this.closeReason,
    this.noRepair = false,
    this.escalationReason,
    this.escalatedAt,
    this.place,
  });

  /// The Firestore document id (issueId in the PRD).
  final String id;
  final IssueType type;

  /// 1 (minor) to 5 (dangerous).
  final int severity;
  final IssueStatus status;

  /// Location of the issue (WGS84 degrees).
  final double lat;
  final double lng;

  /// Geohash of [lat]/[lng], used to find nearby issues for the 30 m merge.
  final String geohash;

  /// PRD section 11, "חישוב ציון העדיפות" (FR-13).
  final int priorityScore;
  final int reportersCount;

  /// Marked urgent by the manager: always first in the route.
  final bool isUrgent;
  final DateTime createdAt;

  /// Short AI description (PRD AI output). Hebrew and Arabic are always
  /// present; English is optional. Max 120 characters each.
  final String descriptionHe;
  final String descriptionAr;
  final String? descriptionEn;

  /// The photo of the first report (a document in `photos`).
  final String? photoId;

  /// True when the AI did not classify the photo ("ממתין לסיווג", US-1):
  /// the AI failed or found no issue, so the type was chosen by hand and
  /// the severity is the default.
  final bool classificationPending;

  /// Priority boosts (FR-39, FR-40). Stored as 0 or 1 in Firestore.
  final bool nearSensitivePlace;
  final bool rainTomorrow;

  /// Closing and verification (FR-21, FR-36). Null while the issue is open.
  final DateTime? closedAt;
  final String? verificationResult;
  final double? verificationConfidence;
  final String? closeReason;

  /// The manager closed it after a check, without a repair (SF-8, FR-60). The
  /// status is then [IssueStatus.fixed], because older apps know no other.
  final bool noRepair;

  /// Escalation (FR-47). Null when the issue was not escalated.
  final String? escalationReason;
  final DateTime? escalatedAt;

  /// Optional street or landmark name, for display only (Hebrew).
  /// Not written by the resident report (SF-2); the mock crew screens use it.
  final String? place;

  /// Whole days since the issue was opened. Computed, never stored.
  int get waitingDays => waitingDaysOn(DateTime.now());

  /// Like [waitingDays], for a given [now] (used in tests).
  int waitingDaysOn(DateTime now) {
    final days = now.difference(createdAt).inDays;
    return days < 0 ? 0 : days;
  }

  /// Returns the description that matches the app language ('he', 'ar' or
  /// 'en'). English falls back to Hebrew when [descriptionEn] is missing.
  String descriptionFor(String languageCode) => switch (languageCode) {
    'ar' => descriptionAr,
    'en' => descriptionEn ?? descriptionHe,
    _ => descriptionHe,
  };
}
