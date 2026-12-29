import '../../models/issue.dart';

/// The numbers on the "מדדים" tab of the ops room (S-8), computed on the
/// device from the same issues stream as the map, so they cost no extra
/// Firestore reads. Always over ALL issues, not the map filter.
class OpsMetrics {
  const OpsMetrics({
    required this.openByType,
    required this.openCount,
    required this.urgentOpenCount,
    required this.fixedLast7Days,
    required this.averageWaitingDays,
  });

  /// How far back "fixed in the last days" looks.
  static const Duration recentWindow = Duration(days: 7);

  /// Open issues (received or planned) of each type; every type is present.
  final Map<IssueType, int> openByType;
  final int openCount;

  /// Open issues marked urgent by the manager.
  final int urgentOpenCount;

  /// Issues closed in the last 7 days.
  final int fixedLast7Days;

  /// Average waiting days of the open issues; null when none is open.
  final double? averageWaitingDays;

  factory OpsMetrics.of(Iterable<Issue> issues, {required DateTime now}) {
    final openByType = {for (final type in IssueType.values) type: 0};
    var urgent = 0;
    var fixedRecently = 0;
    var waitingSum = 0;
    var openCount = 0;
    final since = now.subtract(recentWindow);

    for (final issue in issues) {
      if (issue.status == IssueStatus.fixed) {
        final closedAt = issue.closedAt;
        if (closedAt != null && !closedAt.isBefore(since)) fixedRecently++;
        continue;
      }
      openCount++;
      openByType[issue.type] = openByType[issue.type]! + 1;
      if (issue.isUrgent) urgent++;
      waitingSum += issue.waitingDaysOn(now);
    }

    return OpsMetrics(
      openByType: openByType,
      openCount: openCount,
      urgentOpenCount: urgent,
      fixedLast7Days: fixedRecently,
      averageWaitingDays: openCount == 0 ? null : waitingSum / openCount,
    );
  }
}
