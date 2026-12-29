import '../../models/issue.dart';
import '../priority/priority_breakdown.dart';
import 'issue_filter.dart' show sortForOpsRoom;
import 'recent_days.dart';

/// The three lists of the tab "Status and tasks" (S-8, SF-17, FR-67), from
/// the issues that the ops room already listens to.
class StatusSections {
  const StatusSections({
    required this.planned,
    required this.recentlyFixed,
    required this.received,
  });

  /// Approved by the manager; sorted like the list under the map.
  final List<Issue> planned;

  /// Fixed in the last 7 days (see recent_days.dart), the newest first.
  final List<Issue> recentlyFixed;

  /// Not planned yet; sorted like the list under the map.
  final List<Issue> received;

  factory StatusSections.of(
    Iterable<Issue> issues,
    DateTime now, {
    PriorityBoosts boosts = PriorityBoosts.none,
  }) {
    List<Issue> open(IssueStatus status) => sortForOpsRoom(
      issues.where((issue) => issue.status == status),
      now,
      boosts: boosts,
    );
    return StatusSections(
      planned: open(IssueStatus.planned),
      recentlyFixed: [
        for (final issue in issues)
          if (isRecentlyFixed(issue, now)) issue,
      ]..sort(_newestFirst),
      received: open(IssueStatus.received),
    );
  }

  static int _newestFirst(Issue a, Issue b) {
    final first = a.closedAt;
    final second = b.closedAt;
    // No closing time: closed on this phone a moment ago, so it is newer.
    if (first == null || second == null) {
      if (first == second) return a.id.compareTo(b.id);
      return first == null ? -1 : 1;
    }
    final byTime = second.compareTo(first);
    // The id last, so the list never changes its order by itself.
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }
}
