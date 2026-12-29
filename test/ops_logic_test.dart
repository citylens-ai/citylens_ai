import 'package:citylens_ai/features/ops_room/issue_filter.dart';
import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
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
