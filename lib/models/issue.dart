/// Closed list of issue types (see PRD).
enum IssueType { pothole, brokenLight, waste, brokenSidewalk, other }

/// Issue lifecycle: received -> planned -> fixed.
enum IssueStatus { received, planned, fixed }

/// An open problem in the village that the crew has to handle.
class Issue {
  const Issue({
    required this.id,
    required this.type,
    required this.severity,
    required this.place,
    required this.reportersCount,
    required this.waitingDays,
    required this.status,
    required this.descriptionHe,
    required this.descriptionAr,
    this.descriptionEn,
  });

  final String id;
  final IssueType type;

  /// 1 (minor) to 5 (dangerous).
  final int severity;

  /// Street or landmark name. Kept in Hebrew only (one source of place names).
  final String place;
  final int reportersCount;
  final int waitingDays;
  final IssueStatus status;

  /// Short AI description, like the AI output in the PRD.
  /// Hebrew and Arabic are always present; English is optional
  /// (team decision 08.12.2026, to be recorded in PRD v1.2).
  final String descriptionHe;
  final String descriptionAr;
  final String? descriptionEn;

  /// Returns the description that matches the app language ('he', 'ar' or
  /// 'en'). English falls back to Hebrew when [descriptionEn] is missing.
  String descriptionFor(String languageCode) => switch (languageCode) {
    'ar' => descriptionAr,
    'en' => descriptionEn ?? descriptionHe,
    _ => descriptionHe,
  };
}
