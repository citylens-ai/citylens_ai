import 'package:citylens_ai/features/ops_room/issue_filter.dart';
import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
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
  int daysOld = 1,
  DateTime? closedAt,
}) => Issue(
  id: id,
  type: type,
  severity: severity,
  status: status,
  lat: 32.7,
  lng: 35.3,
  geohash: 's00000000',
  priorityScore: priority,
  reportersCount: 1,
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

    List<String> ids(IssueFilter f) => [for (final i in f.apply(issues)) i.id];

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

    test('urgent first, then priority, then the oldest', () {
      final sorted = IssueFilter.initial.apply([
        issue('low', priority: 20),
        issue('high-new', priority: 50, daysOld: 1),
        issue('high-old', priority: 50, daysOld: 5),
        issue('urgent', priority: 10, urgent: true),
      ]);
      expect(
        [for (final i in sorted) i.id],
        ['urgent', 'high-old', 'high-new', 'low'],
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
