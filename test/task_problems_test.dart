// Problems with a task (SF-8: FR-22, FR-47, FR-59, FR-60): reporting on S-5,
// the routes, the decisions on S-8, and closing without a repair.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/firestore_mappers.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/task_details_screen.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/ops_room/ops_metrics.dart';
import 'package:citylens_ai/features/ops_room/status_sections.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:citylens_ai/features/status_news/status_news.dart';
import 'package:citylens_ai/features/task_problems/needs_decision_section.dart';
import 'package:citylens_ai/features/task_problems/task_problem.dart';
import 'package:citylens_ai/features/village_map/village_map_data.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/fake_seen_repository.dart';
import 'fakes/fake_staff_repository.dart';
import 'fakes/fake_task_problem_repository.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

final _l10n = AppLocalizationsHe();

Issue _issue(
  String id, {
  IssueType type = IssueType.pothole,
  bool urgent = false,
  IssueStatus status = IssueStatus.received,
  bool noRepair = false,
  double lat = 32.7110,
}) => Issue(
  id: id,
  type: type,
  severity: 3,
  status: status,
  lat: lat,
  lng: 35.5610,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime.now().subtract(const Duration(days: 2)),
  descriptionHe: 'TEST $id',
  descriptionAr: 'TEST $id',
  isUrgent: urgent,
  closedAt: status == IssueStatus.fixed ? DateTime.now() : null,
  noRepair: noRepair,
);

TaskProblem _problem(
  String issueId, {
  ProblemState state = ProblemState.waiting,
  ProblemReason reason = ProblemReason.contractor,
  String by = 'worker-1',
  String? text,
  String? photoId,
  DateTime? at,
  DateTime? until,
}) => TaskProblem(
  issueId: issueId,
  state: state,
  reason: reason,
  reportedBy: by,
  reportedAt: at ?? DateTime.now(),
  text: text,
  photoId: photoId,
  postponedUntil: until,
);

DateTime _inDays(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

class _Rig {
  final issues = FakeIssueRepository();
  late final problems = FakeTaskProblemRepository(issues);
  final photos = FakePhotoProcessor();
  final staff = FakeStaffRepository(const [
    StaffMember(uid: 'worker-1', name: 'TEST worker', code: '111111'),
    StaffMember(uid: 'worker-2', name: 'TEST removed', active: false),
  ]);
  Future<String?> Function() takePhoto = () async => null;

  Future<AppLocalizations> open(
    WidgetTester tester, {
    String email = 'crew@test.com',
    Size size = const Size(400, 2400),
    double textScale = 1,
    String language = 'he',
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    setAppLanguage(language);
    await tester.pumpWidget(
      CityLensApp(
        authRepository: FakeAuthRepository(),
        issueRepository: issues,
        taskProblems: problems,
        staffRepository: staff,
        photoProcessor: photos,
        takeReportPhoto: () => takePhoto(),
        locationService: FakeLocationService(),
      ),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppLocalizations(Locale(language));
    await logIn(tester, email, loginLabel: l10n.login);
    await tester.pumpAndSettle();
    return l10n;
  }

  /// As crew: the first task of S-2, and the sheet of S-5.
  Future<AppLocalizations> openSheet(
    WidgetTester tester, {
    Size size = const Size(400, 2400),
    double textScale = 1,
    String language = 'he',
  }) async {
    final l10n = await open(
      tester,
      size: size,
      textScale: textScale,
      language: language,
    );
    await tester.ensureVisible(find.byType(TaskCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TaskCard).first);
    await tester.pumpAndSettle();
    await _tap(tester, l10n.problemAction);
    return l10n;
  }

  /// As manager: the tab "Status and tasks" of S-8.
  Future<AppLocalizations> openTab(
    WidgetTester tester, {
    Size size = const Size(400, 2400),
    double textScale = 1,
    String language = 'he',
  }) async {
    final l10n = await open(
      tester,
      email: 'manager@test.com',
      size: size,
      textScale: textScale,
      language: language,
    );
    await tester.tap(find.text(l10n.tabStatus));
    await tester.pumpAndSettle();
    return l10n;
  }
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

bool _canSend(WidgetTester tester) =>
    tester
        .widget<PrimaryButton>(
          find.widgetWithText(PrimaryButton, _l10n.problemSend),
        )
        .onPressed !=
    null;

List<String> _stops(WidgetTester tester) => [
  for (final card in tester.widgetList<TaskCard>(find.byType(TaskCard)))
    card.issue.id,
];

void main() {
  setUpAll(mockMapCache);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });
  tearDown(() => appAppearance.value = ThemeMode.system);

  group('reporting on S-5 (FR-22)', () {
    testWidgets('a reason is enough; the task leaves the route', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      await rig.openSheet(tester);
      expect(_canSend(tester), isFalse);
      await _tap(tester, _l10n.problemMissingMaterials);
      await _tap(tester, _l10n.problemSend);

      final problem = rig.problems.problems['a']!;
      expect(problem.reason, ProblemReason.missingMaterials);
      expect(problem.reportedBy, 'crew@test.com');
      expect(problem.text, isNull);
      expect(problem.photoId, isNull);
      expect(find.text(_l10n.problemSent), findsOneWidget);
      // S-5 shows it, and the issue itself did not change.
      expect(find.text(_l10n.problemWaiting), findsOneWidget);
      expect(find.text(_l10n.problemAction), findsNothing);
      expect(rig.issues.issues['a']!.status, IssueStatus.received);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard), findsNothing);
      expect(find.text(_l10n.routeLeftOut(1)), findsOneWidget);
    });

    testWidgets('"other" needs a text; only "other" sends it', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      await rig.openSheet(tester);
      await _tap(tester, _l10n.problemOther);
      expect(_canSend(tester), isFalse);
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();
      expect(_canSend(tester), isFalse);
      await tester.enterText(find.byType(TextField), ' TEST text ');
      await tester.pumpAndSettle();
      await _tap(tester, _l10n.problemSafety);
      await _tap(tester, _l10n.problemSend);
      expect(rig.problems.problems['a']!.text, isNull);

      rig.problems.put(_problem('a', state: ProblemState.route));
      await tester.pumpAndSettle();
      await _tap(tester, _l10n.problemAction);
      await _tap(tester, _l10n.problemOther);
      await tester.enterText(find.byType(TextField), ' TEST text ');
      await tester.pumpAndSettle();
      await _tap(tester, _l10n.problemSend);
      expect(rig.problems.problems['a']!.text, 'TEST text');
    });

    testWidgets('the photo is blurred before it is saved (FR-23)', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.takePhoto = () async => 'original.jpg';
      await rig.openSheet(tester);
      await _tap(tester, _l10n.problemSafety);
      await _tap(tester, _l10n.problemAddPhoto);
      expect(rig.photos.processedPaths, ['original.jpg']);
      await _tap(tester, _l10n.problemSend);
      final photo = rig.issues.photos[rig.problems.problems['a']!.photoId]!;
      expect(photo.kind, PhotoKind.escalation);
      expect(photo.jpeg, rig.photos.result);
    });

    testWidgets('a photo that cannot be blurred is not sent', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.takePhoto = () async => 'original.jpg';
      rig.photos.failNext = PhotoProcessingFailure.faceDetectionFailed;
      await rig.openSheet(tester);
      await _tap(tester, _l10n.problemSafety);
      await _tap(tester, _l10n.problemAddPhoto);
      expect(find.text(_l10n.photoProcessingFailed), findsOneWidget);
      await _tap(tester, _l10n.problemSend);
      expect(rig.issues.photos, isEmpty);
      expect(rig.problems.problems['a']!.photoId, isNull);
    });

    testWidgets('offline it waits on the phone, and says so', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      final server = Completer<void>();
      rig.problems.sendWaitsFor = server.future;
      await rig.openSheet(tester);
      await _tap(tester, _l10n.problemSafety);
      await tester.ensureVisible(find.text(_l10n.problemSend));
      await tester.tap(find.text(_l10n.problemSend));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.updateWaiting), findsOneWidget);
      expect(find.text(_l10n.problemSent), findsNothing);
      // The server refuses it later: no crash.
      server.completeError(StateError('permission-denied'));
      await tester.pumpAndSettle();
    });

    for (final (name, change, message) in [
      (
        'another worker was first',
        (_Rig rig) => rig.problems.problems['a'] = _problem('a'),
        _l10n.problemAlreadyReported,
      ),
      (
        'closed in the meantime',
        (_Rig rig) => rig.issues.put(_issue('a', status: IssueStatus.fixed)),
        _l10n.issueClosedMeanwhile,
      ),
      (
        'for another reason',
        (_Rig rig) => rig.problems.writeError = StateError('permission-denied'),
        _l10n.urgentFailed,
      ),
    ]) {
      testWidgets('refused ($name): an error, never a success', (tester) async {
        final rig = _Rig()..issues.put(_issue('a'));
        await rig.openSheet(tester);
        change(rig);
        await _tap(tester, _l10n.problemSafety);
        await _tap(tester, _l10n.problemSend);
        expect(find.text(message), findsOneWidget);
        expect(find.text(_l10n.problemSent), findsNothing);
        // The sheet stays open.
        expect(find.text(_l10n.problemTitle), findsOneWidget);
      });
    }

    testWidgets('a fixed task has no button, and says "no repair"', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      await rig.openSheet(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      rig.issues.closeWithoutRepair('a');
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailsScreen), findsOneWidget);
      expect(find.text(_l10n.problemAction), findsNothing);
      expect(find.text(_l10n.statusNoRepair), findsOneWidget);
      expect(find.text(_l10n.taskAlreadyClosed), findsNothing);
    });

    testWidgets('closing the task as usual is still possible', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      await rig.openSheet(tester);
      await _tap(tester, _l10n.problemSafety);
      await _tap(tester, _l10n.problemSend);
      expect(find.text(_l10n.closeTask), findsOneWidget);
    });
  });

  group('the route', () {
    testWidgets('without tasks that wait or are postponed, even urgent ones', (
      tester,
    ) async {
      final rig = _Rig();
      for (final (i, id) in ['ok', 'wait', 'later', 'due', 'back'].indexed) {
        rig.issues.put(
          _issue(id, urgent: id == 'wait', lat: 32.711 + i * 0.002),
        );
      }
      rig.problems
        ..put(_problem('wait'))
        ..put(
          _problem('later', state: ProblemState.postponed, until: _inDays(1)),
        )
        ..put(_problem('due', state: ProblemState.postponed, until: _inDays(0)))
        ..put(_problem('back', state: ProblemState.route));
      await rig.open(tester);
      expect(_stops(tester), unorderedEquals(['ok', 'due', 'back']));
      expect(find.text(_l10n.routeLeftOut(2)), findsOneWidget);

      rig.problems.put(_problem('wait', state: ProblemState.route));
      await tester.pumpAndSettle();
      expect(_stops(tester).first, 'wait');
    });

    testWidgets('works when the problems cannot be read', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.problems.watchError = StateError('permission-denied');
      await rig.open(tester);
      expect(_stops(tester), ['a']);
      expect(find.text(_l10n.issuesLoadError), findsNothing);
    });
  });

  group('"Needs a decision" on S-8 (FR-47)', () {
    test('the order, and only open tasks that are out of the route', () {
      final now = DateTime.now();
      final old = now.subtract(const Duration(days: 1));
      final entries = undecidedTasks(
        [
          _problem('later', state: ProblemState.postponed, until: _inDays(9)),
          _problem('sooner', state: ProblemState.postponed, until: _inDays(2)),
          _problem('due', state: ProblemState.postponed, until: _inDays(0)),
          _problem('new', at: now),
          _problem('old', at: old),
          _problem('urgent', at: now),
          _problem('fixed'),
          _problem('gone'),
        ],
        [
          for (final id in ['later', 'sooner', 'due', 'new', 'old']) _issue(id),
          _issue('urgent', urgent: true),
          _issue('fixed', status: IssueStatus.fixed),
        ],
        now,
      );
      expect(
        [for (final (_, issue) in entries) issue.id],
        ['urgent', 'old', 'new', 'sooner', 'later'],
      );
    });

    testWidgets('reason, text, photo, name and time, above the lists', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.issues.putPhoto(
        Photo(
          id: 'p',
          issueId: 'a',
          takenBy: 'worker-1',
          kind: PhotoKind.escalation,
          takenAt: DateTime.now(),
          jpeg: Uint8List(4),
        ),
      );
      rig.problems.put(
        _problem('a', reason: ProblemReason.other, text: 'TEST', photoId: 'p'),
      );
      await rig.openTab(tester);
      final section = find.byType(NeedsDecisionSection);
      Finder inSection(Finder finder) =>
          find.descendant(of: section, matching: finder);
      expect(inSection(find.text(_l10n.problemOther)), findsOneWidget);
      expect(inSection(find.text(bidiIsolate('TEST'))), findsOneWidget);
      expect(inSection(find.textContaining('TEST worker')), findsOneWidget);
      expect(inSection(find.byType(Image)), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(_l10n.sectionNeedsDecision)).dy,
        lessThan(tester.getTopLeft(find.text(_l10n.sectionReceived)).dy),
      );
    });

    testWidgets('a removed worker keeps the name; an unknown one has none', (
      tester,
    ) async {
      final rig = _Rig()
        ..issues.put(_issue('a'))
        ..issues.put(_issue('b'))
        ..issues.put(_issue('c'));
      rig.problems
        ..put(_problem('a', by: 'worker-2'))
        ..put(_problem('b', by: 'nobody-knows'))
        ..put(_problem('c', by: 'manager@test.com'));
      await rig.openTab(tester);
      expect(find.textContaining('TEST removed'), findsOneWidget);
      expect(find.textContaining('nobody-knows'), findsNothing);
      expect(
        find.textContaining('${bidiIsolate(_l10n.roleCrew)} ·'),
        findsOneWidget,
      );
      expect(find.textContaining(_l10n.problemByYou), findsOneWidget);
    });

    testWidgets('nothing to decide: no section. A load error is said', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      await rig.openTab(tester);
      expect(find.text(_l10n.sectionNeedsDecision), findsNothing);

      final broken = _Rig()..issues.put(_issue('a'));
      broken.problems.watchError = StateError('permission-denied');
      await tester.pumpWidget(const SizedBox.shrink());
      await broken.openTab(tester);
      expect(find.text(_l10n.problemsLoadError), findsOneWidget);
      expect(find.text(_l10n.sectionReceived), findsOneWidget);
    });

    testWidgets('back to the route', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.problems.put(_problem('a'));
      await rig.openTab(tester);
      await _tap(tester, _l10n.problemDecide);
      await _tap(tester, _l10n.decisionRoute);
      expect(rig.problems.problems['a']!.state, ProblemState.route);
      expect(find.text(_l10n.decisionRouteDone), findsOneWidget);
      expect(find.text(_l10n.sectionNeedsDecision), findsNothing);
    });

    testWidgets('postpone: tomorrow at midnight is the first day', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.problems.put(_problem('a'));
      await rig.openTab(tester);
      await _tap(tester, _l10n.problemDecide);
      await _tap(tester, _l10n.decisionPostpone);
      await tester.tap(
        find
            .descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(TextButton),
            )
            .last,
      );
      await tester.pumpAndSettle();
      final problem = rig.problems.problems['a']!;
      expect(problem.state, ProblemState.postponed);
      expect(problem.postponedUntil, _inDays(1));
      // Still there, to change the decision, but it is not counted.
      expect(find.text(_l10n.problemDecide), findsOneWidget);
      expect(find.text('0'), findsWidgets);
    });

    testWidgets('close without a repair, after a confirmation', (tester) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.problems.put(_problem('a'));
      await rig.openTab(tester);
      await _tap(tester, _l10n.problemDecide);
      await _tap(tester, _l10n.decisionNoRepair);
      await _tap(tester, _l10n.cancel);
      expect(rig.problems.decisions, isEmpty);
      await _tap(tester, _l10n.decisionNoRepair);
      await _tap(tester, _l10n.decisionNoRepairConfirm);
      expect(rig.issues.issues['a']!.noRepair, isTrue);
      expect(rig.issues.closures, isEmpty);
      expect(find.text(_l10n.decisionNoRepairDone), findsOneWidget);
      expect(find.text(_l10n.noRecentlyFixed), findsOneWidget);
    });

    testWidgets('not confirmed by the server: an error, and try again', (
      tester,
    ) async {
      final rig = _Rig()..issues.put(_issue('a'));
      rig.problems
        ..put(_problem('a'))
        ..writeError = TimeoutException('no answer');
      await rig.openTab(tester);
      await _tap(tester, _l10n.problemDecide);
      await _tap(tester, _l10n.decisionRoute);
      expect(find.text(_l10n.decisionNotConfirmed), findsOneWidget);
      expect(find.text(_l10n.decisionRouteDone), findsNothing);
      rig.problems.writeError = null;
      await _tap(tester, _l10n.decisionRoute);
      expect(find.text(_l10n.decisionRouteDone), findsOneWidget);
    });

    for (final (name, change, message) in [
      (
        'another manager decided',
        (_Rig rig) => rig.problems.problems['a'] = _problem(
          'a',
          state: ProblemState.route,
        ),
        _l10n.decisionChangedMeanwhile,
      ),
      (
        'the crew closed the task',
        (_Rig rig) => rig.issues.put(_issue('a', status: IssueStatus.fixed)),
        _l10n.issueClosedMeanwhile,
      ),
    ]) {
      testWidgets('$name: nothing is changed', (tester) async {
        final rig = _Rig()..issues.put(_issue('a'));
        rig.problems.put(_problem('a'));
        await rig.openTab(tester);
        await _tap(tester, _l10n.problemDecide);
        change(rig);
        await _tap(tester, _l10n.decisionRoute);
        expect(find.text(message), findsOneWidget);
        expect(find.text(_l10n.decisionRouteDone), findsNothing);
      });
    }
  });

  group('closed without a repair (FR-60)', () {
    final now = DateTime.now();
    final fixed = _issue('fixed', status: IssueStatus.fixed);
    final checked = _issue('no', status: IssueStatus.fixed, noRepair: true);

    test('is not a repair in the metrics, the chart and the list', () {
      final metrics = OpsMetrics.of([fixed, checked], now: now);
      expect(metrics.fixedLast7Days, 1);
      expect(metrics.openCount, 0);
      expect(
        StatusSections.of([fixed, checked], now).recentlyFixed.map((i) => i.id),
        ['fixed'],
      );
    });

    test('is not on the village map', () async {
      final issues = FakeIssueRepository()
        ..put(fixed)
        ..put(checked);
      final data = VillageMapData(
        issues: issues,
        reports: FakeReportRepository(),
        seen: FakeSeenRepository(issues),
        userId: 'me',
      );
      await pumpEventQueue();
      expect(data.fixed.map((i) => i.id), ['fixed']);
      expect(data.open, isEmpty);
      data.dispose();
    });

    test('has its own words in the three languages', () {
      for (final locale in AppLocalizations.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        expect(checked.statusLabel(l10n), l10n.statusNoRepair);
        expect(fixed.statusLabel(l10n), l10n.statusFixed);
        expect(l10n.statusNoRepair, isNot(l10n.statusFixed));
      }
    });

    test('in Firestore: "fixed" for old apps and one more field', () {
      final time = Timestamp.now();
      expect(issueNoRepairFields(closedAt: time), {
        'status': 'fixed',
        'closedAt': time,
        'noRepair': true,
      });
      final map = issueToFirestore(checked);
      expect(issueFromFirestore('no', map).noRepair, isTrue);
      expect(issueToFirestore(fixed).containsKey('noRepair'), isFalse);
      expect(
        issueFromFirestore('fixed', issueToFirestore(fixed)).noRepair,
        isFalse,
      );
    });

    test('a resident is told once (SF-23)', () async {
      final issues = FakeIssueRepository()..put(_issue('a'));
      final seen = FakeSeenRepository(issues);
      await seen.markSeen(issueId: 'a', userId: 'me');
      final news = StatusNews(
        issues: issues,
        reports: FakeReportRepository(),
        seenRepository: seen,
      );
      await news.start('me');
      await pumpEventQueue();
      issues.closeWithoutRepair('a');
      await Future<void>.delayed(
        StatusNews.settleTime + const Duration(milliseconds: 100),
      );
      expect(news.changes.single.statusLabel(_l10n), _l10n.statusNoRepair);
      news.dispose();
    });
  });

  test('a problem document, and one with an unknown reason', () {
    final at = Timestamp.now();
    final map = newTaskProblemToFirestore(
      issueId: 'a',
      reason: ProblemReason.safety,
      reportedBy: 'u',
      reportedAt: at,
    );
    expect(map.keys, isNot(contains('text')));
    expect(map.keys, isNot(contains('photoId')));
    final problem = taskProblemFromFirestore('a', map);
    expect(problem.reason, ProblemReason.safety);
    expect(problem.state, ProblemState.waiting);
    expect(problem.reportedAt, at.toDate());
    expect(
      () => taskProblemFromFirestore('a', {...map, 'reason': 'new'}),
      throwsFormatException,
    );
  });

  // Before the phone fonts are loaded: like contrast_test.dart, the contrast is
  // measured with the solid letters of the test font.
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('readable in ${mode.name} mode (NFR-10)', () {
      testWidgets('S-5', (tester) async {
        appAppearance.value = mode;
        final rig = _Rig()..issues.put(_issue('a'));
        await rig.openSheet(tester);
        await _tap(tester, _l10n.problemOther);
        rig.problems.writeError = StateError('permission-denied');
        await tester.enterText(find.byType(TextField), 'TEST');
        await tester.pumpAndSettle();
        await _tap(tester, _l10n.problemSend);
        await expectReadable(
          tester,
          'problem sheet',
          within: find.byType(BottomSheet),
        );
      });

      testWidgets('S-8', (tester) async {
        appAppearance.value = mode;
        final rig = _Rig()
          ..issues.put(_issue('a', urgent: true))
          ..issues.put(_issue('b'));
        rig.problems
          ..put(_problem('a'))
          ..put(
            _problem('b', state: ProblemState.postponed, until: _inDays(2)),
          );
        await rig.openTab(tester);
        await expectReadable(tester, 'needs a decision');
        rig.problems.writeError = StateError('x');
        await tester.tap(find.text(_l10n.problemDecide).first);
        await tester.pumpAndSettle();
        await _tap(tester, _l10n.decisionRoute);
        await expectReadable(
          tester,
          'decision sheet',
          within: find.byType(BottomSheet),
        );
        await _tap(tester, _l10n.decisionNoRepair);
        await expectReadable(
          tester,
          'confirmation',
          within: find.byType(AlertDialog),
        );
      });
    });
  }

  group('small phone, 130% text', () {
    setUpAll(loadPhoneFonts);
    for (final language in ['he', 'ar', 'en']) {
      testWidgets('the sheet of S-5, $language', (tester) async {
        final rig = _Rig()..issues.put(_issue('a'));
        final l10n = await rig.openSheet(
          tester,
          size: const Size(320, 568),
          textScale: 1.3,
          language: language,
        );
        await _tap(tester, l10n.problemOther);
        await tester.enterText(find.byType(TextField), 'TEST');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(l10n.problemSend));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await _tap(tester, l10n.problemSend);
        expect(rig.problems.problems, hasLength(1));
      });

      testWidgets('the decision on S-8, $language', (tester) async {
        final rig = _Rig()
          ..issues.put(
            _issue('a', type: IssueType.brokenSidewalk, urgent: true),
          );
        rig.problems.put(
          _problem('a', state: ProblemState.postponed, until: _inDays(3)),
        );
        final l10n = await rig.openTab(
          tester,
          size: const Size(320, 568),
          textScale: 1.3,
          language: language,
        );
        await _tap(tester, l10n.problemDecide);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await _tap(tester, l10n.decisionPostpone);
        expect(tester.takeException(), isNull);
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
        await _tap(tester, l10n.decisionNoRepair);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      });
    }
  });

  test('no Arabic letters in the Hebrew and English texts of this feature', () {
    for (final file in ['app_he.arb', 'app_en.arb']) {
      expect(
        File('lib/l10n/$file').readAsStringSync(),
        isNot(matches(RegExp('[\u0600-\u06FF]'))),
      );
    }
  });
}
