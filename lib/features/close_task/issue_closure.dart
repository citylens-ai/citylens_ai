/// Who closed an issue and when (PRD section 11, IssueClosure entity; FR-21).
///
/// Kept apart from the issue on purpose: residents can read issue documents
/// (FR-33), and the closer's identity must stay with crew and manager only.
/// One closure per issue: the document id is the issue id.
class IssueClosure {
  const IssueClosure({
    required this.issueId,
    required this.closedBy,
    required this.closedAt,
  });

  final String issueId;

  /// The user id of the crew member or manager who closed the issue.
  final String closedBy;
  final DateTime closedAt;
}

/// The values stored in `Issue.verificationResult` (FR-36).
///
/// [fixed], [notFixed] and [unsure] are the AI answers (PRD section 11,
/// "התנהגות ה-AI: אימות תיקון"). [notVerified] means the closing was saved
/// without an AI check ("לא אומת"): in Sprint 01 every closing is saved like
/// this, because the AI check (FR-36) comes in a later milestone.
abstract final class VerificationResults {
  static const String fixed = 'fixed';
  static const String notFixed = 'not_fixed';
  static const String unsure = 'unsure';
  static const String notVerified = 'not_verified';
}
