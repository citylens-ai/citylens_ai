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

  /// Short AI description in both app languages, like the AI output in the PRD.
  final String descriptionHe;
  final String descriptionAr;

  /// Returns the description that matches the app language ('he' or 'ar').
  String descriptionFor(String languageCode) =>
      languageCode == 'ar' ? descriptionAr : descriptionHe;
}
