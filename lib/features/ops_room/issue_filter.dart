import '../../models/issue.dart';
import '../priority/priority_breakdown.dart';

/// Which statuses the ops room shows (S-8, FR-24).
enum StatusFilter {
  /// Received or planned: everything the crew still has to do (default).
  open,
  received,
  planned,
  fixed,
  all;

  bool matches(IssueStatus status) => switch (this) {
    StatusFilter.open => status != IssueStatus.fixed,
    StatusFilter.received => status == IssueStatus.received,
    StatusFilter.planned => status == IssueStatus.planned,
    StatusFilter.fixed => status == IssueStatus.fixed,
    StatusFilter.all => true,
  };
}

/// The filter of the ops room: type, minimum severity and status (FR-24).
/// Runs on the device on the issues stream, so it needs no Firestore
/// indexes and a change shows at once.
class IssueFilter {
  const IssueFilter({
    this.type,
    this.minSeverity = 1,
    this.status = StatusFilter.open,
  });

  /// The default: all types and severities, open issues only.
  static const IssueFilter initial = IssueFilter();

  /// Null = every type.
  final IssueType? type;

  /// 1 = every severity; 4 = "4 and up" (US-8).
  final int minSeverity;
  final StatusFilter status;

  bool get isInitial =>
      type == null && minSeverity == 1 && status == StatusFilter.open;

  bool matches(Issue issue) =>
      (type == null || issue.type == type) &&
      issue.severity >= minSeverity &&
      status.matches(issue.status);

  /// The matching issues, most important first (see [sortForOpsRoom]).
  List<Issue> apply(
    Iterable<Issue> issues,
    DateTime now, {
    PriorityBoosts boosts = PriorityBoosts.none,
  }) => sortForOpsRoom(issues.where(matches), now, boosts: boosts);

  // A copy with one field changed. [type] can be set back to null, so it
  // uses a function to tell "not given" from "null".
  IssueFilter copyWith({
    IssueType? Function()? type,
    int? minSeverity,
    StatusFilter? status,
  }) => IssueFilter(
    type: type == null ? this.type : type(),
    minSeverity: minSeverity ?? this.minSeverity,
    status: status ?? this.status,
  );

  @override
  bool operator ==(Object other) =>
      other is IssueFilter &&
      other.type == type &&
      other.minSeverity == minSeverity &&
      other.status == status;

  @override
  int get hashCode => Object.hash(type, minSeverity, status);
}

/// Urgent first (FR-25), then the highest live score, then the oldest.
///
/// The live score is the one in the explanation line and in the daily route
/// (SF-3). The stored `priorityScore` stays as it was on the day the issue
/// was opened, so new reporters (SF-9) and waiting days would not count.
List<Issue> sortForOpsRoom(
  Iterable<Issue> issues,
  DateTime now, {
  PriorityBoosts boosts = PriorityBoosts.none,
}) {
  // Each score once, not again in every comparison.
  final scored = [
    for (final issue in issues)
      (issue: issue, score: boosts.breakdown(issue, now).total),
  ];
  scored.sort((a, b) {
    if (a.issue.isUrgent != b.issue.isUrgent) return a.issue.isUrgent ? -1 : 1;
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byAge = a.issue.createdAt.compareTo(b.issue.createdAt);
    // The id last, so the list never changes its order by itself.
    return byAge != 0 ? byAge : a.issue.id.compareTo(b.issue.id);
  });
  return [for (final entry in scored) entry.issue];
}
