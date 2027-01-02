import '../../models/issue.dart';

/// "The last 7 days" of the ops room (S-8): today and the 6 days before it,
/// as whole days on the phone's calendar. The section of fixed issues, the
/// metric and the chart all use this file, so their numbers always agree.
const int recentDays = 7;

/// How many issues were opened and fixed on one day (SF-17, FR-69).
class DayCount {
  const DayCount({
    required this.day,
    required this.opened,
    required this.fixed,
  });

  /// Midnight at the start of the day, in the time zone of the phone.
  final DateTime day;

  /// New issues. A report that joined an open issue (SF-9) opens nothing.
  final int opened;
  final int fixed;
}

/// Whole calendar days from [at] to [now]: 0 today, 1 yesterday.
///
/// Not hours divided by 24: a day can have 23 or 25 hours (summer time). The
/// UTC dates below only count days. A time that is a little ahead of the
/// phone (the server writes the times) counts as today.
int calendarDaysAgo(DateTime at, DateTime now) {
  final a = at.toLocal();
  final b = now.toLocal();
  final days = DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  return days < 0 ? 0 : days;
}

/// The day [issue] was closed, with or without a repair, like
/// [calendarDaysAgo]; null when it is open.
///
/// A closed issue without a closing time was closed on this phone and is
/// still waiting for the server, which writes the time: that is today.
int? closedDaysAgo(Issue issue, DateTime now) {
  if (issue.status != IssueStatus.fixed) return null;
  final closedAt = issue.closedAt;
  return closedAt == null ? 0 : calendarDaysAgo(closedAt, now);
}

/// The day [issue] was fixed, like [closedDaysAgo]; also null when it was
/// closed without a repair (SF-8, FR-60), which is not a repair in any count.
int? fixedDaysAgo(Issue issue, DateTime now) =>
    issue.noRepair ? null : closedDaysAgo(issue, now);

/// Midnight at the start of the first of the [recentDays] days.
DateTime startOfRecentDays(DateTime now) {
  final today = now.toLocal();
  return DateTime(today.year, today.month, today.day - (recentDays - 1));
}

bool isRecentlyFixed(Issue issue, DateTime now) {
  final days = fixedDaysAgo(issue, now);
  return days != null && days < recentDays;
}

/// One [DayCount] for each of the last [recentDays] days, the oldest first
/// and today last. Days without issues are there too, with 0.
List<DayCount> countRecentDays(Iterable<Issue> issues, DateTime now) {
  // Index 0 is today.
  final opened = List.filled(recentDays, 0);
  final fixed = List.filled(recentDays, 0);
  for (final issue in issues) {
    final openedAgo = calendarDaysAgo(issue.createdAt, now);
    if (openedAgo < recentDays) opened[openedAgo]++;
    final fixedAgo = fixedDaysAgo(issue, now);
    if (fixedAgo != null && fixedAgo < recentDays) fixed[fixedAgo]++;
  }
  final today = now.toLocal();
  return [
    for (var ago = recentDays - 1; ago >= 0; ago--)
      DayCount(
        day: DateTime(today.year, today.month, today.day - ago),
        opened: opened[ago],
        fixed: fixed[ago],
      ),
  ];
}
