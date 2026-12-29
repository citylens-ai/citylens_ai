// The tab "Status and tasks" of S-8, planning an issue, and the chart of the
// last 7 days (SF-17: FR-67, FR-68, FR-69), in Hebrew.

import 'dart:async';

import 'package:citylens_ai/features/ops_room/issue_card.dart';
import 'package:citylens_ai/features/ops_room/issue_update.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/ops_room/status_section_header.dart';
import 'package:citylens_ai/features/ops_room/weekly_trend_chart.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_issue_repository.dart';
import 'ops_room_test.dart' show openOpsRoom;

final _l10n = AppLocalizationsHe();

Issue _issue(
  String id, {
  IssueStatus status = IssueStatus.received,
  int severity = 3,
  bool urgent = false,
  int openedDaysAgo = 0,
  DateTime? closedAt,
}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: severity,
  status: status,
  lat: 32.70 + severity / 1000,
  lng: 35.30,
  geohash: 's00000000',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: _daysAgo(openedDaysAgo),
  descriptionHe: id,
  descriptionAr: id,
  isUrgent: urgent,
  closedAt: closedAt,
);

/// Whole days back on the calendar, at the time of now.
DateTime _daysAgo(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days, now.hour, now.minute);
}

Issue _fixed(String id, {required int daysAgo, int openedDaysAgo = 30}) =>
    _issue(
      id,
      status: IssueStatus.fixed,
      openedDaysAgo: openedDaysAgo,
      closedAt: _daysAgo(daysAgo),
    );

Future<FakeIssueRepository> _openTab(
  WidgetTester tester,
  List<Issue> issues, {
  Size size = const Size(400, 2400),
}) async {
  final repo = await openOpsRoom(tester, issues: issues);
  // Tall, so that the three sections are on the screen together.
  tester.view.physicalSize = size * 3;
  await tester.pumpAndSettle();
  await tester.tap(find.text(_l10n.tabStatus));
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _openSheet(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey(id)));
  await tester.pumpAndSettle();
}

/// The headers from top to bottom: title and count.
Map<String, int> _headers(WidgetTester tester) => {
  for (final header in tester.widgetList<StatusSectionHeader>(
    find.byType(StatusSectionHeader),
  ))
    header.title: header.count,
};

List<String> _cards(WidgetTester tester) => [
  for (final card in tester.widgetList<IssueCard>(find.byType(IssueCard)))
    card.issue.id,
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the sections (FR-67)', () {
    testWidgets('three sections in the order of the work, with counts', (
      tester,
    ) async {
      await _openTab(tester, [
        _issue('r1', severity: 1),
        _issue('r5', severity: 5),
        _issue('p', status: IssueStatus.planned),
        _fixed('f-old', daysAgo: 6),
        _fixed('f-new', daysAgo: 0),
        _fixed('too-old', daysAgo: 7),
      ]);
      expect(_headers(tester), {
        'התקבלו וטרם תוכננו': 2,
        'מתוכננות': 1,
        'תוקנו ב-7 הימים האחרונים': 2,
      });
      expect(_cards(tester), ['r5', 'r1', 'p', 'f-new', 'f-old']);
      // Comparing maps ignores the order, so check it on the screen, with
      // each hint under its own title.
      final fromTop = [
        for (final text in [
          _l10n.sectionReceived,
          _l10n.sectionReceivedHint,
          _l10n.sectionPlanned,
          _l10n.sectionPlannedHint,
          _l10n.metricFixed7Days,
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(fromTop, [...fromTop]..sort());
      expect(fromTop.toSet(), hasLength(5));
      expect(find.byType(OpsIssuesMap), findsNothing);
    });

    testWidgets('it says that "planned" is an approval and not a date', (
      tester,
    ) async {
      await _openTab(tester, []);
      expect(find.text(_l10n.sectionPlannedHint), findsOneWidget);
      expect(_l10n.sectionPlannedHint, contains('זה לא תאריך'));
      expect(find.text(_l10n.sectionReceivedHint), findsOneWidget);
    });

    testWidgets('every empty section says so', (tester) async {
      await _openTab(tester, []);
      expect(_headers(tester).values, [0, 0, 0]);
      for (final text in [
        _l10n.noPlanned,
        _l10n.noRecentlyFixed,
        _l10n.noReceived,
      ]) {
        expect(find.text(text), findsOneWidget);
      }
    });

    testWidgets('the filter of the map does not change it', (tester) async {
      await openOpsRoom(tester, issues: [_issue('a'), _issue('b')]);
      await tester.tap(find.text('סוג: הכול'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('פסולת').last);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.noMatchingIssues), findsOneWidget);
      await tester.tap(find.text(_l10n.tabStatus));
      await tester.pumpAndSettle();
      expect(_headers(tester)[_l10n.sectionPlanned], 0);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('b')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const ValueKey('b')), findsOneWidget);
    });

    testWidgets('300 issues: only the cards near the screen are built', (
      tester,
    ) async {
      await _openTab(tester, [
        for (var i = 0; i < 300; i++)
          _issue('i$i', status: IssueStatus.planned),
      ], size: const Size(400, 800));
      expect(_headers(tester)[_l10n.sectionPlanned], 300);
      expect(
        find.byType(IssueCard, skipOffstage: false).evaluate().length,
        lessThan(20),
      );
    });

    testWidgets('a header is read as one, as a heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await _openTab(tester, [_issue('p', status: IssueStatus.planned)]);
      final node = tester.getSemantics(find.text(_l10n.sectionPlanned));
      expect(node.label, '${_l10n.sectionPlanned}\n1');
      expect(node.flagsCollection.isHeader, isTrue);
      semantics.dispose();
    });
  });

  group('planning an issue (FR-68)', () {
    testWidgets('plan it, and take it back', (tester) async {
      final repo = await _openTab(tester, [_issue('x')]);
      await _openSheet(tester, 'x');
      expect(find.text(_l10n.unplanAction), findsNothing);
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pumpAndSettle();
      expect(repo.issues['x']!.status, IssueStatus.planned);
      expect(find.text(_l10n.markedPlanned), findsOneWidget);
      expect(_headers(tester)[_l10n.sectionPlanned], 1);
      expect(_headers(tester)[_l10n.sectionReceived], 0);

      await _openSheet(tester, 'x');
      expect(find.text(_l10n.markPlannedAction), findsNothing);
      await tester.tap(find.text(_l10n.unplanAction));
      await tester.pumpAndSettle();
      expect(repo.issues['x']!.status, IssueStatus.received);
      expect(_headers(tester)[_l10n.sectionReceived], 1);
    });

    testWidgets('a fixed issue has neither button', (tester) async {
      await _openTab(tester, [_fixed('x', daysAgo: 1)]);
      await _openSheet(tester, 'x');
      expect(find.text(_l10n.taskDetailsTitle), findsOneWidget);
      expect(find.text(_l10n.markPlannedAction), findsNothing);
      expect(find.text(_l10n.unplanAction), findsNothing);
      expect(find.text(_l10n.markUrgentAction), findsNothing);
    });

    testWidgets('closed while the sheet is open: the buttons go away', (
      tester,
    ) async {
      final repo = await _openTab(tester, [_issue('x')]);
      await _openSheet(tester, 'x');
      expect(find.text(_l10n.markPlannedAction), findsOneWidget);
      repo.put(_fixed('x', daysAgo: 0));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.markPlannedAction), findsNothing);
      expect(find.text(_l10n.unplanAction), findsNothing);
      expect(find.text(_l10n.taskDetailsTitle), findsOneWidget);
    });

    testWidgets('two quick taps send one change and show no error', (
      tester,
    ) async {
      final repo = await _openTab(tester, [_issue('x')]);
      await _openSheet(tester, 'x');
      final server = Completer<void>();
      repo.updateWaitsFor = server.future;
      final button = find.text(_l10n.markPlannedAction);
      // No pump between them: the button is still the old one.
      await tester.tap(button);
      await tester.tap(button);
      server.complete();
      await tester.pumpAndSettle();
      expect(repo.plannedCalls, 1);
      expect(repo.issues['x']!.status, IssueStatus.planned);
      expect(find.text(_l10n.markedPlanned), findsOneWidget);
      expect(find.text(_l10n.urgentFailed), findsNothing);
    });

    testWidgets('refused, but another manager already did it: no error', (
      tester,
    ) async {
      final repo = await _openTab(tester, [_issue('x')]);
      await _openSheet(tester, 'x');
      repo.plannedError = StateError('permission-denied');
      // Not pumped: this phone does not show the other change yet.
      repo.put(_issue('x', status: IssueStatus.planned));
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pumpAndSettle();
      // Above all, the tap did not take the issue back to "received".
      expect(repo.issues['x']!.status, IssueStatus.planned);
      expect(find.text(_l10n.markedPlanned), findsOneWidget);
      expect(find.text(_l10n.urgentFailed), findsNothing);
    });

    testWidgets('the crew closed it at the same moment: a clear message, and '
        'it stays fixed', (tester) async {
      final repo = await _openTab(tester, [_issue('x')]);
      await _openSheet(tester, 'x');
      repo.put(_fixed('x', daysAgo: 0));
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.issueClosedMeanwhile), findsOneWidget);
      expect(repo.issues['x']!.status, IssueStatus.fixed);
    });

    testWidgets('refused for another reason: a message, and the sheet stays', (
      tester,
    ) async {
      final repo = await _openTab(tester, [_issue('x')]);
      repo.plannedError = StateError('permission-denied');
      await _openSheet(tester, 'x');
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.urgentFailed), findsOneWidget);
      repo.plannedError = null;
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pumpAndSettle();
      expect(repo.issues['x']!.status, IssueStatus.planned);
    });

    for (final (name, action) in [
      ('planned', _l10n.markPlannedAction),
      ('urgent', _l10n.markUrgentAction),
    ]) {
      testWidgets('no connection, "$name": waits a moment, then says that it '
          'will be sent', (tester) async {
        final repo = await _openTab(tester, [_issue('x')]);
        repo.updateWaitsFor = Completer<void>().future;
        await _openSheet(tester, 'x');
        await tester.tap(find.text(action));
        await tester.pump();
        // The list below already changed, but the button did not turn into
        // its opposite.
        expect(find.text(action), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.pump(issueUpdateTimeout);
        await tester.pumpAndSettle();
        expect(find.text(_l10n.updateWaiting), findsOneWidget);
        expect(find.text(_l10n.taskDetailsTitle), findsNothing); // closed
      });
    }

    testWidgets('the sheet closed by hand while saving: the screen stays', (
      tester,
    ) async {
      final repo = await _openTab(tester, [_issue('x')]);
      final server = Completer<void>();
      repo.updateWaitsFor = server.future;
      await _openSheet(tester, 'x');
      await tester.tap(find.text(_l10n.markPlannedAction));
      await tester.pump();
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(seconds: 1));
      server.complete();
      await tester.pumpAndSettle();
      expect(find.text(_l10n.dashboardTitle), findsOneWidget);
      expect(find.text(_l10n.markedPlanned), findsOneWidget);
    });
  });

  group('the chart of the last 7 days (FR-69)', () {
    Future<void> openMetrics(WidgetTester tester, List<Issue> issues) async {
      await _openTab(tester, issues);
      await tester.tap(find.text(_l10n.tabMetrics));
      await tester.pumpAndSettle();
    }

    final issues = [
      _issue('a', openedDaysAgo: 0),
      _issue('b', openedDaysAgo: 0),
      _issue('c', openedDaysAgo: 3, status: IssueStatus.planned),
      _issue('old', openedDaysAgo: 9),
      _fixed('d', daysAgo: 3, openedDaysAgo: 6),
      _fixed('e', daysAgo: 7),
    ];

    testWidgets('the bars and the sums are the real numbers', (tester) async {
      await openMetrics(tester, issues);
      expect(find.text('נפתחו: 4'), findsOneWidget);
      expect(find.text('תוקנו: 1'), findsOneWidget);
      final heights = [
        for (final bar in find.byKey(const ValueKey('trend bar')).evaluate())
          bar.size!.height,
      ];
      // Opened and fixed, 6 days ago to today; the highest is 2.
      expect(heights, [44, 0, 0, 0, 0, 0, 44, 44, 0, 0, 0, 0, 88, 0]);
    });

    testWidgets('no issues: no bars, and zeros', (tester) async {
      await openMetrics(tester, []);
      for (final bar in find.byKey(const ValueKey('trend bar')).evaluate()) {
        expect(bar.size!.height, 0);
      }
      expect(find.text('נפתחו: 0'), findsOneWidget);
    });

    testWidgets('a screen reader reads every day in words', (tester) async {
      final semantics = tester.ensureSemantics();
      await openMetrics(tester, issues);
      final labels = <String>[];
      void visit(SemanticsNode node) {
        if (node.label.isNotEmpty) labels.add(node.label);
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(tester.getSemantics(find.byType(WeeklyTrendChart)));
      final days = [
        for (final l in labels)
          if (l.startsWith('יום')) l,
      ];
      expect(days, hasLength(7));
      expect(days.first, endsWith(': נפתחו 1, תוקנו 0'));
      expect(days[3], endsWith(': נפתחו 1, תוקנו 1'));
      expect(days.last, endsWith(': נפתחו 2, תוקנו 0'));
      expect(days.last, contains('${DateTime.now().day}'));
      semantics.dispose();
    });
  });
}
