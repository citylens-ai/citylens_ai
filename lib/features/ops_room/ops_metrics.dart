import '../../models/issue.dart';
import 'recent_days.dart';

/// The numbers on the "מדדים" tab of the ops room (S-8), computed on the
/// device from the same issues stream as the map, so they cost no extra
/// Firestore reads. Always over ALL issues, not the map filter.
class OpsMetrics {
  const OpsMetrics({
    required this.openByType,
    required this.openCount,
    required this.urgentOpenCount,
    required this.days,
    required this.averageWaitingDays,
  });

  /// Open issues (received or planned) of each type; every type is present.
  final Map<IssueType, int> openByType;
  final int openCount;

  /// Open issues marked urgent by the manager.
  final int urgentOpenCount;

  /// Opened and fixed on each of the last 7 days, today last (FR-69).
  final List<DayCount> days;

  /// Issues closed in the last 7 days: the sum of the chart, so the card and
  /// the chart cannot show different numbers.
  int get fixedLast7Days => days.fold(0, (sum, day) => sum + day.fixed);

  /// Average waiting days of the open issues; null when none is open.
  final double? averageWaitingDays;

  factory OpsMetrics.of(Iterable<Issue> issues, {required DateTime now}) {
    final openByType = {for (final type in IssueType.values) type: 0};
    var urgent = 0;
    var waitingSum = 0;
    var openCount = 0;

    for (final issue in issues) {
      if (issue.status == IssueStatus.fixed) continue;
      openCount++;
      openByType[issue.type] = openByType[issue.type]! + 1;
      if (issue.isUrgent) urgent++;
      waitingSum += issue.waitingDaysOn(now);
    }

    return OpsMetrics(
      openByType: openByType,
      openCount: openCount,
      urgentOpenCount: urgent,
      days: countRecentDays(issues, now),
      averageWaitingDays: openCount == 0 ? null : waitingSum / openCount,
    );
  }
}
