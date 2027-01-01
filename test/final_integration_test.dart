// How the features of both students work together: problems with a task (SF-8),
// the AI check of a repair (SF-24), the ops room (SF-17), the village map
// (SF-22) and the message to the resident (SF-23).

import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/close_task/repair_check.dart';
import 'package:citylens_ai/features/close_task/repair_check_card.dart';
import 'package:citylens_ai/features/close_task/repair_checker.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/ops_room/issue_action_sheet.dart';
import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
import 'package:citylens_ai/features/ops_room/recent_days.dart';
import 'package:citylens_ai/features/task_problems/needs_decision_section.dart';
import 'package:citylens_ai/features/task_problems/task_problem.dart';
import 'package:citylens_ai/features/task_problems/task_problem_card.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/fake_seen_repository.dart';
import 'fakes/fake_task_problem_repository.dart';
import 'fakes/map_cache.dart';
import 'widget_test.dart' show logIn;

final _l10n = AppLocalizationsHe();

Issue _issue(
  String id, {
  IssueStatus status = IssueStatus.received,
  bool noRepair = false,
}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: 3,
  status: status,
  lat: 32.711,
  lng: 35.561,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime.now().subtract(const Duration(days: 2)),
  descriptionHe: 'TEST $id',
  descriptionAr: 'TEST $id',
  photoId: 'before',
  closedAt: status == IssueStatus.fixed ? DateTime.now() : null,
  noRepair: noRepair,
);

void main() {
  setUpAll(mockMapCache);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  late FakeIssueRepository issues;
  late FakeTaskProblemRepository problems;
  late FakeSeenRepository seen;
  late int asked;
  late Future<String?> Function() answer;

  setUp(() {
    issues = FakeIssueRepository()
      ..put(_issue('a'))
      ..putPhoto(
        Photo(
          id: 'before',
          issueId: 'a',
          takenBy: 'r',
          kind: PhotoKind.report,
          takenAt: DateTime(2026, 12, 10),
          jpeg: Uint8List.fromList([1]),
        ),
      );
    problems = FakeTaskProblemRepository(issues);
    seen = FakeSeenRepository(issues);
    asked = 0;
    answer = () async => '{"result": "fixed", "confidence": 0.9}';
  });

  Future<void> open(
    WidgetTester tester,
    String user, {
    bool withAi = true,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(400, 2400) * 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CityLensApp(
        authRepository: FakeAuthRepository(),
        issueRepository: issues,
        reportRepository: FakeReportRepository(),
        seenRepository: seen,
        taskProblems: problems,
        photoProcessor: FakePhotoProcessor(),
        locationService: FakeLocationService(),
        takeAfterPhoto: (context, {original}) async => Uint8List.fromList([2]),
        repairChecker: withAi
            ? RepairChecker(
                modelCall: (before, after, type) {
                  asked++;
                  return answer();
                },
              )
            : null,
      ),
    );
    await tester.pumpAndSettle();
    await logIn(tester, '$user@test.com', loginLabel: _l10n.login);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
  }

  /// S-5 of the only task.
  Future<void> openTask(WidgetTester tester) async {
    await tester.tap(find.byType(TaskCard).first);
    await tester.pumpAndSettle();
  }

  Future<void> takePhotoAndClose(WidgetTester tester) async {
    await tap(tester, _l10n.takeAfterPhoto);
    await tester.pumpAndSettle();
    await tap(tester, _l10n.closeTask);
  }

  group('a task with a reported problem, closed as usual', () {
    for (final withAi in [true, false]) {
      testWidgets(withAi ? 'with the AI check' : 'without it', (tester) async {
        await open(tester, 'crew', withAi: withAi);
        await openTask(tester);
        await problems.report(
          issueId: 'a',
          userId: 'other',
          reason: ProblemReason.contractor,
        );
        await tester.pumpAndSettle();
        // Both are on S-5: the problem, and the closing.
        expect(find.byType(TaskProblemCard), findsOneWidget);
        expect(find.text(_l10n.problemWaiting), findsOneWidget);

        await takePhotoAndClose(tester);
        await tester.pumpAndSettle();
        expect(asked, withAi ? 1 : 0);
        expect(issues.issues['a']!.status, IssueStatus.fixed);
        expect(issues.issues['a']!.noRepair, isFalse);
        expect(
          issues.closures['a']!.check?.result,
          withAi ? RepairResult.fixed : null,
        );
        // Nothing is left for the manager to decide, and it is a repair.
        final now = DateTime.now();
        expect(
          undecidedTasks(problems.problems.values, issues.issues.values, now),
          isEmpty,
        );
        expect(OpsMetrics.of(issues.issues.values, now: now).fixedLast7Days, 1);
      });
    }
  });

  group('closed without a repair', () {
    testWidgets('by the manager: the AI is not asked, and S-8 and S-5 show no '
        'answer of it', (tester) async {
      problems.put(
        TaskProblem(
          issueId: 'a',
          state: ProblemState.waiting,
          reason: ProblemReason.notFound,
          reportedBy: 'crew',
          reportedAt: DateTime.now(),
        ),
      );
      await open(tester, 'manager');
      await tap(tester, _l10n.tabStatus);
      await tester.pumpAndSettle();
      for (final text in [
        _l10n.problemDecide,
        _l10n.decisionNoRepair,
        _l10n.decisionNoRepairConfirm,
      ]) {
        await tap(tester, text);
        await tester.pumpAndSettle();
      }
      expect(issues.issues['a']!.noRepair, isTrue);
      expect(asked, 0);
      expect(issues.closures, isEmpty);

      final context = tester.element(find.byType(Scaffold).first);
      for (final (noRepair, cards) in [
        (true, findsNothing),
        (false, findsOneWidget), // a repair does show the card
      ]) {
        issues.put(_issue('a', status: IssueStatus.fixed, noRepair: noRepair));
        final issue = issues.issues['a']!;
        unawaited(
          showIssueActionSheet(context, issue, live: ValueNotifier([issue])),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RepairCheckCard), cards);
        await tap(tester, _l10n.taskDetailsTitle);
        await tester.pumpAndSettle();
        expect(find.byType(RepairCheckCard), cards);
        expect(
          find.text(_l10n.statusNoRepair),
          noRepair ? findsOneWidget : findsNothing,
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('while the AI looks at the photos: the answer closes nothing', (
      tester,
    ) async {
      final hold = Completer<String?>();
      answer = () => hold.future;
      await open(tester, 'crew');
      await openTask(tester);
      await takePhotoAndClose(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(asked, 1);
      issues.closeWithoutRepair('a');
      await tester.pump();
      hold.complete('{"result": "fixed", "confidence": 0.9}');
      await tester.pumpAndSettle();
      expect(issues.closures, isEmpty);
      expect(issues.issues['a']!.noRepair, isTrue);
      expect(find.byType(RepairCheckCard), findsNothing);
      expect(find.text(_l10n.statusNoRepair), findsOneWidget);
    });

    test('the chart of the last 7 days: opened, but not fixed', () {
      final days = countRecentDays([
        _issue('fixed', status: IssueStatus.fixed),
        _issue('no', status: IssueStatus.fixed, noRepair: true),
      ], DateTime.now());
      expect([for (final day in days) day.fixed], [0, 0, 0, 0, 0, 0, 1]);
      expect([for (final day in days) day.opened], [0, 0, 0, 0, 2, 0, 0]);
    });

    testWidgets('the message to the resident says "no repair", not "fixed"', (
      tester,
    ) async {
      await seen.markSeen(issueId: 'a', userId: 'resident@test.com');
      await open(tester, 'resident');
      issues.closeWithoutRepair('a');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final type = IssueType.pothole.label(_l10n);
      expect(
        find.text(_l10n.statusNewsOne(type, _l10n.statusNoRepair)),
        findsOneWidget,
      );
      expect(
        find.text(_l10n.statusNewsOne(type, _l10n.statusFixed)),
        findsNothing,
      );
    });
  });
}
