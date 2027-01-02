// The results of a period (SF-27, FR-26): the days, what is counted, and the
// average response time.

import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
import 'package:citylens_ai/features/ops_room/period_metrics.dart';
import 'package:citylens_ai/features/ops_room/recent_days.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2027, 1, 20, 12);

/// Open when [closedAt] is not given; [isWaiting] is a closing that the server
/// did not confirm yet.
Issue _issue(
  DateTime createdAt, {
  DateTime? closedAt,
  bool noRepair = false,
  bool isWaiting = false,
}) => Issue(
  id: '$createdAt',
  type: IssueType.pothole,
  severity: 3,
  status: closedAt == null && !isWaiting
      ? IssueStatus.received
      : IssueStatus.fixed,
  lat: 32.7,
  lng: 35.3,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: createdAt,
  closedAt: closedAt,
  noRepair: noRepair,
  descriptionHe: 'd',
  descriptionAr: 'd',
);

PeriodMetrics _metrics(
  List<Issue> issues,
  DateTime first,
  DateTime last, {
  DateTime? now,
}) => PeriodMetrics.of(issues, MetricsPeriod(first, last), now: now ?? _now);

void _expectDays(MetricsPeriod period, DateTime first, DateTime last) {
  expect(period.first, first);
  expect(period.last, last);
}

void main() {
  group('the dates', () {
    test('7 and 30 days include today', () {
      _expectDays(
        MetricsPeriod.of(PeriodChoice.last7Days, _now),
        DateTime(2027, 1, 14),
        DateTime(2027, 1, 20),
      );
      _expectDays(
        MetricsPeriod.of(PeriodChoice.last30Days, _now),
        DateTime(2026, 12, 22),
        DateTime(2027, 1, 20),
      );
    });

    test('this month: from the 1st, also on the 1st itself', () {
      _expectDays(
        MetricsPeriod.of(PeriodChoice.thisMonth, _now),
        DateTime(2027),
        DateTime(2027, 1, 20),
      );
      _expectDays(
        MetricsPeriod.of(PeriodChoice.thisMonth, DateTime(2027, 2, 1, 0, 1)),
        DateTime(2027, 2),
        DateTime(2027, 2),
      );
    });

    test('30 days stay 30 days over every change of the clock', () {
      // Every day of 2027, so also the ones without midnight, in the time
      // zone of this computer.
      for (var day = 1; day <= 365; day++) {
        for (final hour in [0, 12, 23]) {
          final now = DateTime(2027, 1, day, hour, 30);
          for (final (choice, days) in [
            (PeriodChoice.last7Days, 7),
            (PeriodChoice.last30Days, 30),
          ]) {
            final period = MetricsPeriod.of(choice, now);
            expect(
              calendarDaysAgo(period.first, now),
              days - 1,
              reason: '$now',
            );
            expect(calendarDaysAgo(period.last, now), 0, reason: '$now');
          }
        }
      }
    });
  });

  group('what is counted', () {
    test('the first and the last day are whole', () {
      final metrics = _metrics(
        [
          _issue(DateTime(2027, 1, 4, 23, 59)),
          _issue(DateTime(2027, 1, 5)),
          _issue(DateTime(2027, 1, 7, 23, 59, 59)),
          _issue(DateTime(2027, 1, 8)),
        ],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect(metrics.opened, 2);
    });

    test('a period around 28.3.2027, when midnight can be missing', () {
      final day = DateTime(2027, 3, 28);
      final metrics = _metrics(
        [
          _issue(DateTime(2027, 3, 27, 23, 59)),
          _issue(DateTime(2027, 3, 28, 1)),
          _issue(DateTime(2027, 3, 28, 23, 59)),
          _issue(DateTime(2027, 3, 29)),
        ],
        day,
        day,
        now: DateTime(2027, 4, 2, 0, 30),
      );
      expect(metrics.opened, 2);
    });

    test('opened before the period and fixed in it: only fixed', () {
      final metrics = _metrics(
        [_issue(DateTime(2026, 11, 1), closedAt: DateTime(2027, 1, 6))],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect((metrics.opened, metrics.fixed), (0, 1));
      expect(metrics.averageResponse, const Duration(days: 66));
    });

    test('opened in the period and fixed after it: only opened', () {
      final metrics = _metrics(
        [_issue(DateTime(2027, 1, 6), closedAt: DateTime(2027, 1, 9))],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect((metrics.opened, metrics.fixed), (1, 0));
      expect(metrics.averageResponse, isNull);
      expect(metrics.isEmpty, isFalse);
    });

    test('closed without a repair: an own number, never in the average', () {
      final metrics = _metrics(
        [
          _issue(DateTime(2027, 1, 5), closedAt: DateTime(2027, 1, 7)),
          _issue(
            DateTime(2026),
            closedAt: DateTime(2027, 1, 7),
            noRepair: true,
          ),
        ],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect((metrics.fixed, metrics.closedWithoutRepair), (1, 1));
      expect(metrics.averageResponse, const Duration(days: 2));
    });

    test(
      'a closing that waits for the server is today, not in the average',
      () {
        final issues = [
          _issue(DateTime(2027, 1, 19), isWaiting: true),
          _issue(DateTime(2027, 1, 19), isWaiting: true, noRepair: true),
        ];
        final today = DateTime(2027, 1, 20);
        final metrics = _metrics(issues, today, today);
        expect((metrics.fixed, metrics.closedWithoutRepair), (1, 1));
        expect((metrics.measured, metrics.averageResponse), (0, null));
        final before = _metrics(issues, DateTime(2027), DateTime(2027, 1, 18));
        expect(before.isEmpty, isTrue);
      },
    );

    test('closed before it was opened: fixed, but not in the average', () {
      final metrics = _metrics(
        [
          _issue(DateTime(2027, 1, 7, 12), closedAt: DateTime(2027, 1, 7, 11)),
          _issue(DateTime(2027, 1, 6, 12), closedAt: DateTime(2027, 1, 7, 12)),
        ],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect((metrics.fixed, metrics.measured), (2, 1));
      expect(metrics.averageResponse, const Duration(days: 1));
    });

    test('UTC times count on the day of the phone', () {
      final opened = DateTime(2027, 1, 5, 0, 30);
      final closed = DateTime(2027, 1, 7, 23, 30);
      final metrics = _metrics(
        [_issue(opened.toUtc(), closedAt: closed.toUtc())],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect((metrics.opened, metrics.fixed), (1, 1));
    });

    test('nothing in the period', () {
      final metrics = _metrics(
        [_issue(DateTime(2026, 5))],
        DateTime(2027, 1, 5),
        DateTime(2027, 1, 7),
      );
      expect(metrics.isEmpty, isTrue);
    });
  });

  test('the last 7 days equal the card and the chart', () {
    for (final now in [
      _now,
      DateTime(2027, 1, 3, 0, 5),
      DateTime(2027, 3, 28, 12),
      DateTime(2027, 4, 1, 23, 50),
      DateTime(2027, 11, 2, 23, 30),
    ]) {
      final issues = [
        // One every 7 hours, over 20 days; also a little in the future.
        for (var hours = -7; hours < 480; hours += 7)
          _issue(
            now.subtract(Duration(hours: hours + 30)),
            closedAt: hours.isEven
                ? now.subtract(Duration(hours: hours))
                : null,
            isWaiting: hours % 5 == 0,
            noRepair: hours % 3 == 0,
          ),
      ];
      final metrics = PeriodMetrics.of(
        issues,
        MetricsPeriod.of(PeriodChoice.last7Days, now),
        now: now,
      );
      final current = OpsMetrics.of(issues, now: now);
      expect(metrics.fixed, current.fixedLast7Days);
      expect(metrics.fixed, greaterThan(0));
      expect(
        metrics.opened,
        current.days.fold(0, (sum, day) => sum + day.opened),
      );
    }
  });

  test('hours under one day, then days, with one decimal', () {
    for (final (time, value, inDays) in [
      (const Duration(minutes: 2), 0.0, false),
      (const Duration(minutes: 90), 1.5, false),
      (const Duration(hours: 23, minutes: 50), 23.8, false),
      // Would be "24.0 hours".
      (const Duration(hours: 23, minutes: 58), 1.0, true),
      (const Duration(hours: 24), 1.0, true),
      (const Duration(hours: 36), 1.5, true),
      (const Duration(days: 12, hours: 6), 12.3, true),
    ]) {
      expect(responseTimeOf(time), (value: value, inDays: inDays));
    }
  });
}
