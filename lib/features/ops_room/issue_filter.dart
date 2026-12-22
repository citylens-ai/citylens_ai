import '../../models/issue.dart';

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

  /// The matching issues, most important first: urgent, then the highest
  /// priority, then the oldest.
  List<Issue> apply(Iterable<Issue> issues) =>
      issues.where(matches).toList()..sort(compareForOpsRoom);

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

/// Urgent first (FR-25), then by priority score, then the oldest first.
int compareForOpsRoom(Issue a, Issue b) {
  if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
  final byPriority = b.priorityScore.compareTo(a.priorityScore);
  if (byPriority != 0) return byPriority;
  return a.createdAt.compareTo(b.createdAt);
}
