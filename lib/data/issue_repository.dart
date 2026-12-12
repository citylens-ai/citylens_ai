import '../models/issue.dart';

/// Reads issues. The screens use this interface, never Firestore directly,
/// so tests can pass a fake (same pattern as AuthRepository).
///
/// Shared by several features: SF-2 uses [getIssue] and [watchIssue];
/// SF-3..SF-6 add their own queries here (for example the open issues for
/// the daily route or the ops room). Add new methods; do not change the
/// signatures of existing ones, so code that already uses them keeps working.
///
/// Issues are created only together with their first report and photo, in
/// one batch: see ReportRepository.submit.
abstract class IssueRepository {
  /// The issue with [id], or null when it does not exist.
  Future<Issue?> getIssue(String id);

  /// The issue with [id] now and after every change (null when missing).
  /// Used for live status updates (FR-8).
  Stream<Issue?> watchIssue(String id);
}
