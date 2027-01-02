import 'package:citylens_ai/features/ops_room/issue_filter.dart';
import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
import 'package:citylens_ai/features/ops_room/recent_days.dart';
import 'package:citylens_ai/features/ops_room/status_sections.dart';
import 'package:citylens_ai/features/priority/priority_breakdown.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 13, 12);

Issue issue(
  String id, {
  IssueType type = IssueType.pothole,
  int severity = 3,
  IssueStatus status = IssueStatus.received,
  bool urgent = false,
  int priority = 30,
  int reporters = 1,
  double lat = 32.7,
  int daysOld = 1,
  DateTime? closedAt,
}) => Issue(
  id: id,
  type: type,
  severity: severity,
  status: status,
  lat: lat,
  lng: 35.3,
  geohash: 's00000000',
  priorityScore: priority,
  reportersCount: reporters,
  createdAt: _now.subtract(Duration(days: daysOld)),
  descriptionHe: 'd',
  descriptionAr: 'd',
  isUrgent: urgent,
  closedAt: closedAt,
);

void main() {
  group('IssueFilter (FR-24)', () {
    final issues = [
      issue('a', severity: 2),
      issue('b', severity: 4, type: IssueType.waste),
      issue('c', severity: 5, status: IssueStatus.planned),
      issue('d', severity: 5, status: IssueStatus.fixed),
    ];

    List<String> ids(IssueFilter f) => [
      for (final i in f.apply(issues, _now)) i.id,
    ];

    test('the default shows open issues only', () {
      expect(IssueFilter.initial.isInitial, isTrue);
      expect(ids(IssueFilter.initial), unorderedEquals(['a', 'b', 'c']));
    });

    test('severity 4 and up (US-8)', () {
      expect(
        ids(const IssueFilter(minSeverity: 4)),
        unorderedEquals(['b', 'c']),
      );
    });

    test('type and status', () {
      expect(ids(const IssueFilter(type: IssueType.waste)), ['b']);
      expect(ids(const IssueFilter(status: StatusFilter.fixed)), ['d']);
      expect(ids(const IssueFilter(status: StatusFilter.all)), hasLength(4));
      expect(
        ids(const IssueFilter(type: IssueType.waste, minSeverity: 5)),
        isEmpty,
      );
    });

    test('copyWith can set the type back to "all"', () {
      const f = IssueFilter(type: IssueType.waste);
      expect(f.copyWith(type: () => null).type, isNull);
      expect(f.copyWith(minSeverity: 4).type, IssueType.waste);
    });
  });

  group('order of the S-8 list: the live score', () {
    List<String> order(
      List<Issue> issues, [
      PriorityBoosts boosts = PriorityBoosts.none,
    ]) => [
      for (final i in IssueFilter.initial.apply(issues, _now, boosts: boosts))
        i.id,
    ];

    test('urgent first, then the score, then the oldest, then the id', () {
      expect(
        order([
          issue('low', severity: 2),
          // Both 50 + 2 + 14: more than 14 waiting days add nothing.
          issue('high-20-days', severity: 5, daysOld: 20),
          issue('high-30-days', severity: 5, daysOld: 30),
          issue('b-same', severity: 3),
          issue('a-same', severity: 3),
          issue('urgent', severity: 1, urgent: true),
        ]),
        ['urgent', 'high-30-days', 'high-20-days', 'a-same', 'b-same', 'low'],
      );
    });

    test('more reporters move an issue up (SF-9)', () {
      // Same severity, and "one" is older: without reporters it is first.
      final one = issue('one', daysOld: 2);
      expect(order([issue('three', daysOld: 1), one]), ['one', 'three']);
      expect(order([one, issue('three', daysOld: 1, reporters: 3)]), [
        'three',
        'one',
      ]);
    });

    test('the stored score does not count', () {
      expect(
        order([
          issue('stored-high', severity: 2, priority: 99),
          issue('live-high', severity: 4, priority: 0),
        ]),
        ['live-high', 'stored-high'],
      );
    });

    test('waiting days count', () {
      // 30 + 2 + 14 against 40 + 2 + 1.
      expect(
        order([
          issue('new', severity: 4, daysOld: 1),
          issue('old', severity: 3, daysOld: 14),
        ]),
        ['old', 'new'],
      );
    });

    test('a sensitive place and rain count (FR-39, FR-40)', () {
      final issues = [
        issue('far', type: IssueType.waste, lat: 32.8, daysOld: 3),
        issue('near', type: IssueType.waste),
        issue('pothole', lat: 32.8, daysOld: 2),
      ];
      expect(order(issues), ['far', 'pothole', 'near']);
      const school = SensitivePlace(
        id: 'node/1',
        type: SensitivePlaceType.school,
        lat: 32.7,
        lng: 35.3,
      );
      expect(
        order(
          issues,
          const PriorityBoosts(places: [school], rainTomorrow: true),
        ),
        ['near', 'pothole', 'far'],
      );
    });
  });

  group('the last 7 days: today and the 6 days before (SF-17)', () {
    Issue fixed(String id, DateTime? at) =>
        issue(id, status: IssueStatus.fixed, daysOld: 40, closedAt: at);

    test('whole days, not 168 hours', () {
      // Now is 13.12 at 12:00, so the first day is 7.12.
      expect(isRecentlyFixed(fixed('a', DateTime(2026, 12, 7)), _now), isTrue);
      expect(
        isRecentlyFixed(fixed('b', DateTime(2026, 12, 6, 23, 59)), _now),
        isFalse,
      );
      expect(isRecentlyFixed(issue('open'), _now), isFalse);
    });

    test('one entry per day, the oldest first, also without issues', () {
      final days = countRecentDays([
        issue('today', daysOld: 0),
        issue('yesterday', daysOld: 1),
        issue('6 days ago', daysOld: 6),
        issue('7 days ago', daysOld: 7),
        fixed('f1', DateTime(2026, 12, 12, 0, 1)),
        fixed('f2', DateTime(2026, 12, 12, 23, 59)),
        fixed('old', DateTime(2026, 12)),
      ], _now);
      expect([for (final d in days) d.day.day], [7, 8, 9, 10, 11, 12, 13]);
      expect([for (final d in days) d.opened], [1, 0, 0, 0, 0, 1, 1]);
      expect([for (final d in days) d.fixed], [0, 0, 0, 0, 0, 2, 0]);
    });

    test('an issue opened and fixed on one day counts in both', () {
      final day = countRecentDays([
        issue('x', status: IssueStatus.fixed, daysOld: 0, closedAt: _now),
      ], _now).last;
      expect((day.opened, day.fixed), (1, 1));
    });

    test('a closing that waits for the server counts as today', () {
      expect(isRecentlyFixed(fixed('x', null), _now), isTrue);
      expect(countRecentDays([fixed('x', null)], _now).last.fixed, 1);
    });

    test('a server time just after midnight counts as today', () {
      final late = DateTime(2026, 12, 13, 23, 59, 59);
      final ahead = fixed('x', DateTime(2026, 12, 14, 0, 0, 2));
      expect(countRecentDays([ahead], late).last.fixed, 1);
    });

    test('the days follow the calendar over a month, a year and the change '
        'of the clock', () {
      expect(calendarDaysAgo(DateTime(2026, 12, 31, 23), DateTime(2027)), 1);
      for (final now in [
        DateTime(2027, 1, 3),
        // Around the clock changes of 2027 in Israel.
        DateTime(2027, 3, 28, 0, 30),
        DateTime(2027, 11, 2, 23, 30),
      ]) {
        final days = countRecentDays(const [], now);
        expect(days, hasLength(7));
        for (final (i, d) in days.indexed) {
          // The start of the day: not always 00:00. In some time zones the
          // clock skips midnight (28.3.2027 in Beirut).
          expect(d.day, DateTime(now.year, now.month, now.day - 6 + i));
          expect(calendarDaysAgo(d.day, now), 6 - i);
        }
      }
    });

    test('UTC times count on the day of the phone', () {
      final at = DateTime(2026, 12, 12, 0, 30);
      expect(calendarDaysAgo(at.toUtc(), _now), calendarDaysAgo(at, _now));
    });

    test('the section, the metric and the chart agree', () {
      final issues = [
        fixed('a', DateTime(2026, 12, 7)),
        fixed('b', DateTime(2026, 12, 6, 23, 59)),
        fixed('c', DateTime(2026, 12, 6, 12, 1)), // less than 168 hours ago
        fixed('d', _now),
        fixed('e', null),
      ];
      final metrics = OpsMetrics.of(issues, now: _now);
      expect(metrics.fixedLast7Days, 3);
      expect(StatusSections.of(issues, _now).recentlyFixed, hasLength(3));
    });
  });

  group('StatusSections (SF-17, FR-67)', () {
    List<String> ids(List<Issue> issues) => [for (final i in issues) i.id];

    test('every issue is in its own section, sorted', () {
      final sections = StatusSections.of([
        issue('r-low', severity: 1),
        issue('r-high', severity: 5),
        issue('r-urgent', severity: 1, urgent: true),
        issue('p-few', status: IssueStatus.planned),
        issue('p-many', status: IssueStatus.planned, reporters: 5),
        for (final (id, hours) in [('f-old', 50), ('f-new', 1), ('f-mid', 9)])
          issue(
            id,
            status: IssueStatus.fixed,
            closedAt: _now.subtract(Duration(hours: hours)),
          ),
        issue('f-waiting', status: IssueStatus.fixed),
        issue(
          'f-too-old',
          status: IssueStatus.fixed,
          closedAt: DateTime(2026, 12),
        ),
      ], _now);
      expect(ids(sections.planned), ['p-many', 'p-few']);
      expect(ids(sections.recentlyFixed), [
        'f-waiting',
        'f-new',
        'f-mid',
        'f-old',
      ]);
      expect(ids(sections.received), ['r-urgent', 'r-high', 'r-low']);
    });

    test('the open sections use the live score with the boosts', () {
      final issues = [
        issue('waste', type: IssueType.waste, daysOld: 3),
        issue('pothole', daysOld: 1),
      ];
      expect(ids(StatusSections.of(issues, _now).received), [
        'waste',
        'pothole',
      ]);
      expect(
        ids(
          StatusSections.of(
            issues,
            _now,
            boosts: const PriorityBoosts(rainTomorrow: true),
          ).received,
        ),
        ['pothole', 'waste'],
      );
    });
  });

  group('OpsMetrics', () {
    test('counts open by type, urgent, fixed this week, average wait', () {
      final m = OpsMetrics.of([
        issue('a', type: IssueType.pothole, daysOld: 2),
        issue('b', type: IssueType.pothole, daysOld: 4, urgent: true),
        issue('c', type: IssueType.waste, daysOld: 6),
        // Fixed 3 days ago: counted. Fixed 10 days ago: not counted.
        issue(
          'd',
          status: IssueStatus.fixed,
          closedAt: _now.subtract(const Duration(days: 3)),
          urgent: true,
        ),
        issue(
          'e',
          status: IssueStatus.fixed,
          closedAt: _now.subtract(const Duration(days: 10)),
        ),
      ], now: _now);

      expect(m.openCount, 3);
      expect(m.openByType[IssueType.pothole], 2);
      expect(m.openByType[IssueType.waste], 1);
      expect(m.openByType[IssueType.other], 0);
      // A fixed urgent issue is not "urgent" any more.
      expect(m.urgentOpenCount, 1);
      expect(m.fixedLast7Days, 1);
      expect(m.averageWaitingDays, 4);
    });

    test('no open issues: no average', () {
      final m = OpsMetrics.of([], now: _now);
      expect(m.openCount, 0);
      expect(m.averageWaitingDays, isNull);
    });
  });
}
