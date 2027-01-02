// The results of a period that the manager chose (S-8, SF-27, FR-26). Pure
// Dart, computed from the issues that S-8 already has.
//
// Days are counted only with [calendarDaysAgo] and [closedDaysAgo], like the
// card and the chart of the last 7 days, so the numbers always agree.

import '../../models/issue.dart';
import 'recent_days.dart';

enum PeriodChoice { last7Days, last30Days, thisMonth, ownDates }

/// Whole calendar days of the phone; [first] and [last] are both included.
///
/// Only the year, month and day of each are used. The hour is not always 0: on
/// some days the clock skips midnight.
class MetricsPeriod {
  const MetricsPeriod(this.first, this.last);

  /// [choice] must not be [PeriodChoice.ownDates].
  factory MetricsPeriod.of(PeriodChoice choice, DateTime now) {
    final today = now.toLocal();
    final (year, month, day) = (today.year, today.month, today.day);
    return MetricsPeriod(switch (choice) {
      PeriodChoice.last7Days => DateTime(year, month, day - (recentDays - 1)),
      PeriodChoice.last30Days => DateTime(year, month, day - 29),
      PeriodChoice.thisMonth => DateTime(year, month),
      PeriodChoice.ownDates => throw ArgumentError.value(choice),
    }, DateTime(year, month, day));
  }

  final DateTime first;
  final DateTime last;
}

class PeriodMetrics {
  const PeriodMetrics({
    required this.opened,
    required this.fixed,
    required this.closedWithoutRepair,
    required this.measured,
    required this.averageResponse,
  });

  factory PeriodMetrics.of(
    Iterable<Issue> issues,
    MetricsPeriod period, {
    required DateTime now,
  }) {
    final firstAgo = calendarDaysAgo(period.first, now);
    final lastAgo = calendarDaysAgo(period.last, now);
    bool isInside(int? daysAgo) =>
        daysAgo != null && daysAgo <= firstAgo && daysAgo >= lastAgo;

    var opened = 0;
    var fixed = 0;
    var closedWithoutRepair = 0;
    var measured = 0;
    var sum = Duration.zero;
    for (final issue in issues) {
      if (isInside(calendarDaysAgo(issue.createdAt, now))) opened++;
      if (!isInside(closedDaysAgo(issue, now))) continue;
      if (issue.noRepair) {
        closedWithoutRepair++;
        continue;
      }
      fixed++;
      // Without a closing time the server did not answer yet. A closing before
      // the opening can only come from a wrong clock.
      final closedAt = issue.closedAt;
      if (closedAt == null || closedAt.isBefore(issue.createdAt)) continue;
      measured++;
      sum += closedAt.difference(issue.createdAt);
    }
    return PeriodMetrics(
      opened: opened,
      fixed: fixed,
      closedWithoutRepair: closedWithoutRepair,
      measured: measured,
      averageResponse: measured == 0 ? null : sum ~/ measured,
    );
  }

  /// Issues opened in the period, also when they were closed later.
  final int opened;

  /// Issues repaired in the period, also when they were opened before it.
  final int fixed;

  /// Closed by the manager without a repair (SF-8): not in [fixed], and not in
  /// [averageResponse].
  final int closedWithoutRepair;

  /// How many of [fixed] are in [averageResponse].
  final int measured;

  /// From the opening to the repair. Null when nothing could be measured.
  final Duration? averageResponse;

  /// Nothing happened in the period: no number may be shown as a result.
  bool get isEmpty => opened == 0 && fixed == 0 && closedWithoutRepair == 0;
}

/// A length of time for one card, rounded to one decimal. Elapsed time, not
/// calendar days: 36 hours are 1.5 days.
({double value, bool inDays}) responseTimeOf(Duration time) {
  double rounded(double value) => (value * 10).round() / 10;
  final hours = rounded(time.inSeconds / Duration.secondsPerHour);
  // After rounding, so that "24.0 hours" is never shown.
  return hours < 24
      ? (value: hours, inDays: false)
      : (value: rounded(time.inSeconds / Duration.secondsPerDay), inDays: true);
}
