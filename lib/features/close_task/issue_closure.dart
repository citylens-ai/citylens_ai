import 'repair_check.dart';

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
    this.check,
  });

  final String issueId;

  /// The user id of the crew member or manager who closed the issue.
  final String closedBy;
  final DateTime closedAt;

  /// What the AI said about the repair (SF-24). Null: it was not asked or did
  /// not answer.
  final RepairCheck? check;
}

/// The values of `verificationResult` (FR-36).
///
/// [fixed], [notFixed] and [unsure] are the AI answers (PRD section 11,
/// "התנהגות ה-AI: אימות תיקון"). They are stored only in the closure, which
/// residents cannot read. The issue itself always says [notVerified].
abstract final class VerificationResults {
  static const String fixed = 'fixed';
  static const String notFixed = 'not_fixed';
  static const String unsure = 'unsure';
  static const String notVerified = 'not_verified';
}
