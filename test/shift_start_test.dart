// S-10 shift opening and the shift on S-2 (SF-26, FR-44, US-20).

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/route_access.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/daily_route/daily_route_controller.dart';
import 'package:citylens_ai/features/daily_route/daily_route_screen.dart';
import 'package:citylens_ai/features/daily_route/route_texts.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/ops_room/dashboard_screen.dart';
import 'package:citylens_ai/features/report/new_report_screen.dart';
import 'package:citylens_ai/features/shift_start/crew_shift.dart';
import 'package:citylens_ai/features/shift_start/materials.dart';
import 'package:citylens_ai/features/shift_start/shift_bar.dart';
import 'package:citylens_ai/features/shift_start/shift_start_screen.dart';
import 'package:citylens_ai/features/shift_start/shift_store.dart';
import 'package:citylens_ai/features/task_problems/task_problem.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'back_button_test.dart' show AndroidBack;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/fake_task_problem_repository.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

Issue _issue(int i, IssueType type, {bool urgent = false}) => Issue(
  id: 'i$i',
  type: type,
  severity: 3,
  status: IssueStatus.received,
  lat: 32.7110 + i * 0.001,
  lng: 35.5610 + i * 0.001,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
  isUrgent: urgent,
);

final _six = [
  for (var i = 0; i < 3; i++) _issue(i, IssueType.pothole, urgent: i == 0),
  for (var i = 3; i < 6; i++) _issue(i, IssueType.brokenLight),
];

class _App {
  _App(this.tester, this.l10n);

  final WidgetTester tester;
  final AppLocalizations l10n;
  final auth = FakeAuthRepository();
  final issues = FakeIssueRepository();
  late final problems = FakeTaskProblemRepository(issues);
  DateTime now = DateTime(2027, 1, 4, 7);

  Future<void> pump() async {
    // A new key: like closing the app and opening it again.
    await tester.pumpWidget(
      CityLensApp(
        key: UniqueKey(),
        authRepository: auth,
        issueRepository: issues,
        photoProcessor: FakePhotoProcessor(),
        locationService: FakeLocationService(),
        reportRepository: FakeReportRepository(issues: issues),
        taskProblems: problems,
        shiftStore: const ShiftStore(),
        clock: () => now,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(String text) async {
    final finder = find.text(text).last;
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMenu() async {
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
  }

  Future<void> endShift() async {
    await tap(l10n.endShift);
    await tap(l10n.endShift); // the button of the dialog, above the other one
  }
}

Future<_App> _open(
  WidgetTester tester, {
  List<Issue>? tasks,
  String email = 'crew@test.com',
  String language = 'he',
  Size size = const Size(360, 1400),
  double textScale = 1,
  void Function(_App app)? before,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  const bars = FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(language);
  final app = _App(tester, lookupAppLocalizations(Locale(language)));
  (tasks ?? _six).forEach(app.issues.put);
  before?.call(app);
  await app.pump();
  await logIn(tester, email, loginLabel: app.l10n.login);
  return app;
}

/// Nothing is cut, every text is at least 16, and every button is big enough.
/// [scrolled]: a row may be half under the edge of the list, so its size is
/// measured without the edge.
Future<void> _expectGood(WidgetTester tester, {bool scrolled = false}) async {
  for (final element in find.byType(RichText).evaluate()) {
    final text = (element.widget as RichText).text;
    final plain = text.toPlainText();
    if (plain.contains('OpenStreetMap')) continue;
    final paragraph = element.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse, reason: plain);
    text.visitChildren((span) {
      if (span.style?.fontFamily == 'MaterialIcons') return true;
      final size = span.style?.fontSize;
      if (size != null) expect(size, greaterThanOrEqualTo(16), reason: plain);
      return true;
    });
  }
  for (final row in find.byType(CheckboxListTile).evaluate()) {
    expect(row.size!.height, greaterThanOrEqualTo(48));
  }
  if (!scrolled) {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  }
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.light;
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
  });

  testWidgets('S-10 shows the numbers of S-2 and the materials, and the shift '
      'opens S-2', (tester) async {
    final app = await _open(tester);
    expect(find.byType(ShiftStartScreen), findsOneWidget);
    expect(find.byType(DailyRouteScreen), findsNothing);
    final plan = tester
        .widget<ShiftStartScreen>(find.byType(ShiftStartScreen))
        .route
        .plan!;
    expect(find.text('6'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // urgent
    expect(find.text(routeKm(plan)), findsOneWidget);
    expect(find.text(routeDuration(plan)), findsOneWidget);
    for (final need in materialsFor(_six.map((i) => i.type))) {
      expect(need.tasks, 3);
    }
    // 3 potholes, two bags each.
    expect(find.textContaining('6 שקים של 25'), findsOneWidget);
    expect(find.text(app.l10n.materialsEstimate), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNWidgets(4));

    await app.tap(app.l10n.startShift);
    expect(find.byType(ShiftStartScreen), findsNothing);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    expect(
      find.text(app.l10n.routeTotals(6, routeKm(plan), routeDuration(plan))),
      findsOneWidget,
    );
  });

  testWidgets('a mark stays for the shift, also in the list on S-2, and is '
      'gone after it', (tester) async {
    final app = await _open(tester);
    await app.tap(app.l10n.materialColdAsphalt);
    bool marked() => tester
        .widget<CheckboxListTile>(
          find.ancestor(
            of: find.text(app.l10n.materialColdAsphalt),
            matching: find.byType(CheckboxListTile),
          ),
        )
        .value!;
    expect(marked(), isTrue);
    await app.tap(app.l10n.startShift);
    await app.tap(app.l10n.materialsTitle);
    expect(marked(), isTrue);

    // Another pothole: two more bags are needed.
    app.issues.put(_issue(7, IssueType.pothole));
    await tester.pumpAndSettle();
    expect(marked(), isFalse);

    await tester.tapAt(const Offset(180, 40)); // outside the sheet
    await tester.pumpAndSettle();
    await app.endShift();
    expect(find.byType(ShiftStartScreen), findsOneWidget);
    expect(marked(), isFalse);
  });

  testWidgets('ending asks first', (tester) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    await app.tap(app.l10n.endShift);
    expect(find.text(app.l10n.endShiftMessage), findsOneWidget);
    await app.tap(app.l10n.cancel);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    await app.endShift();
    expect(find.byType(ShiftStartScreen), findsOneWidget);
    expect(find.byType(DailyRouteScreen), findsNothing);
  });

  testWidgets('"other" has a note and no materials', (tester) async {
    final app = await _open(tester, tasks: [_issue(0, IssueType.other)]);
    expect(find.text(app.l10n.materialsOther(1)), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.text(app.l10n.materialsEstimate), findsNothing);
  });

  testWidgets('no open tasks: a message, and a shift can start', (
    tester,
  ) async {
    final app = await _open(tester, tasks: []);
    expect(find.text(app.l10n.noOpenTasks), findsOneWidget);
    expect(find.text(app.l10n.materialsTitle), findsNothing);
    await app.tap(app.l10n.startShift);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    expect(find.text(app.l10n.noOpenTasks), findsOneWidget);
    // The list of materials is empty, and says why.
    await app.tap(app.l10n.materialsTitle);
    expect(find.text(app.l10n.noOpenTasks), findsNWidgets(2));
  });

  testWidgets('a task with a problem is left out, with the same notice '
      '(SF-8)', (tester) async {
    final app = await _open(
      tester,
      before: (app) => app.problems.put(
        TaskProblem(
          issueId: 'i0',
          reportedBy: 'crew',
          reason: ProblemReason.values.first,
          reportedAt: DateTime(2027, 1, 3),
          state: ProblemState.waiting,
        ),
      ),
    );
    expect(find.text('5'), findsOneWidget);
    expect(find.text(app.l10n.routeLeftOut(1)), findsOneWidget);
    expect(find.textContaining('4 שקים של 25'), findsOneWidget);
    await app.tap(app.l10n.startShift);
    expect(find.text(app.l10n.routeLeftOut(1)), findsOneWidget);
  });

  testWidgets('offline: the last route and a notice; online it goes away', (
    tester,
  ) async {
    final app = await _open(tester, before: (app) => app.issues.offline = true);
    await tester.pump(DailyRouteController.offlineAfter);
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.routeMayBeOld), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    await app.tap(app.l10n.startShift);
    expect(find.text(app.l10n.routeMayBeOld), findsOneWidget);
    app.issues.offline = false;
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.routeMayBeOld), findsNothing);
  });

  testWidgets('offline without a saved route: not "no open tasks"', (
    tester,
  ) async {
    final app = await _open(
      tester,
      tasks: [],
      before: (app) => app.issues.offline = true,
    );
    // logIn waits for the spinner to stop, which is until the message.
    await tester.pumpAndSettle();
    expect(find.text(app.l10n.noSavedTasks), findsOneWidget);
    expect(find.text(app.l10n.noOpenTasks), findsNothing);
    await app.tap(app.l10n.startShift);
    expect(find.text(app.l10n.noSavedTasks), findsOneWidget);
  });

  testWidgets('load error: a message, and a shift can start', (tester) async {
    final app = await _open(
      tester,
      before: (app) => app.issues.watchError = StateError('denied'),
    );
    expect(find.text(app.l10n.issuesLoadError), findsOneWidget);
    await app.tap(app.l10n.startShift);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
  });

  testWidgets('an active shift: the app opens on S-2, and never a second '
      'shift', (tester) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    final started = app.now;
    app.now = started.add(const Duration(hours: 3));
    await app.pump();
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    final saved = await const ShiftStore().load('crew@test.com', app.now);
    expect(saved!.startedAt, started);

    // 16 hours after the start it is over.
    app.now = started.add(maxShift);
    await app.pump();
    expect(find.byType(ShiftStartScreen), findsOneWidget);
  });

  testWidgets('a shift that ended while the phone slept: S-10 when the app is '
      'opened', (tester) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    app.now = app.now.add(maxShift);
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.byType(ShiftStartScreen), findsOneWidget);
  });

  testWidgets('sign-out during a shift; another worker has none; the first '
      'one finds the own shift again', (tester) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    await app.openMenu();
    await app.tap(app.l10n.logout);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    app.auth
      ..addWorker('second@test.com', code: 'AB2345')
      ..withFirstPassword.clear();
    await logIn(tester, 'second@test.com');
    expect(find.byType(ShiftStartScreen), findsOneWidget);
    await app.openMenu();
    await app.tap(app.l10n.logout);
    await logIn(tester, 'crew@test.com');
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    expect(find.byType(ShiftStartScreen), findsNothing);
  });

  testWidgets('sign-out behind the "End shift?" dialog keeps the shift', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    await app.tap(app.l10n.endShift);
    await app.auth.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(app.l10n.endShiftMessage), findsNothing);
    await logIn(tester, 'crew@test.com');
    expect(find.byType(DailyRouteScreen), findsOneWidget);
  });

  testWidgets('a role change during a shift opens the new home', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.tap(app.l10n.startShift);
    app.auth.changeRole('crew@test.com', UserRole.resident);
    await tester.pumpAndSettle();
    expect(find.byType(NewReportScreen), findsOneWidget);
    expect(find.byType(DailyRouteScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the manager starts on S-8 and opens S-2 without a shift', (
    tester,
  ) async {
    final app = await _open(tester, email: 'manager@test.com');
    expect(find.byType(DashboardScreen), findsOneWidget);
    await app.openMenu();
    expect(find.text(app.l10n.shiftStartTitle), findsNothing);
    await app.tap(app.l10n.dailyRouteTitle);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    expect(find.byType(ShiftBar), findsNothing);
  });

  testWidgets('Back and the side menu, before and during a shift', (
    tester,
  ) async {
    final back = AndroidBack(tester);
    final app = await _open(tester);
    // Before: the menu has S-10 and not S-2.
    await app.openMenu();
    final menu = find.byType(AppDrawer);
    Finder inMenu(String text) =>
        find.descendant(of: menu, matching: find.text(text));
    expect(inMenu(app.l10n.shiftStartTitle), findsOneWidget);
    expect(inMenu(app.l10n.dailyRouteTitle), findsNothing);
    await back.press();
    expect(menu, findsNothing);
    expect(back.appClosed, isFalse);

    // Another screen, and home again from the menu.
    await app.openMenu();
    await app.tap(app.l10n.newReportTitle);
    expect(find.byType(NewReportScreen), findsOneWidget);
    await app.openMenu();
    await app.tap(app.l10n.shiftStartTitle);
    expect(find.byType(ShiftStartScreen), findsOneWidget);
    expect(find.byType(NewReportScreen), findsNothing);

    await app.tap(app.l10n.startShift);
    await app.openMenu();
    expect(inMenu(app.l10n.shiftStartTitle), findsNothing);
    expect(inMenu(app.l10n.dailyRouteTitle), findsOneWidget);
    await back.press();

    // Back closes the dialog, and then the app: never S-10 behind S-2.
    await app.tap(app.l10n.endShift);
    await back.press();
    expect(find.text(app.l10n.endShiftMessage), findsNothing);
    expect(back.appClosed, isFalse);
    await tester.tap(find.byType(TaskCard).first);
    await tester.pumpAndSettle();
    await back.press();
    expect(find.byType(DailyRouteScreen), findsOneWidget);
    await back.press();
    expect(back.appClosed, isTrue);
  });

  test('who may open S-10 (FR-3)', () {
    expect(canOpenRoute(AppRoutes.shiftStart, UserRole.crew), isTrue);
    for (final role in [UserRole.manager, UserRole.resident, null]) {
      expect(canOpenRoute(AppRoutes.shiftStart, role), isFalse);
    }
    expect(
      homeRouteFor(UserRole.crew, beforeShift: true),
      AppRoutes.shiftStart,
    );
    expect(homeRouteFor(UserRole.crew), AppRoutes.dailyRoute);
    expect(
      homeRouteFor(UserRole.manager, beforeShift: true),
      AppRoutes.dashboard,
    );
  });

  final allTypes = [
    for (final (i, type) in IssueType.values.indexed) _issue(i, type),
  ];
  for (final language in ['he', 'ar', 'en']) {
    for (final (size, scale, mode) in [
      (const Size(360, 640), 1.0, ThemeMode.light),
      (const Size(360, 640), 1.3, ThemeMode.dark),
      (const Size(640, 360), 1.3, ThemeMode.light),
    ]) {
      testWidgets('$language ${size.width.toInt()}x${size.height.toInt()}, '
          'text x$scale, ${mode.name}: nothing is cut', (tester) async {
        appAppearance.value = mode;
        final app = await _open(
          tester,
          language: language,
          size: size,
          textScale: scale,
          tasks: allTypes,
        );
        // The button is there without scrolling.
        expect(find.text(app.l10n.startShift).hitTestable(), findsOneWidget);
        await _expectGood(tester, scrolled: true);
        final list = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ShiftStartScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        for (var i = 0; i < 12; i++) {
          final position = list.position;
          if (position.pixels >= position.maxScrollExtent) break;
          position.jumpTo(
            (position.pixels + 150).clamp(0, position.maxScrollExtent),
          );
          await tester.pumpAndSettle();
          await _expectGood(tester, scrolled: true);
        }
        expect(find.text(app.l10n.shiftOnlyOnPhone), findsOneWidget);

        await app.tap(app.l10n.startShift);
        await _expectGood(tester);
        await app.tap(app.l10n.endShift);
        await _expectGood(tester);
        await app.tap(app.l10n.cancel);
        await app.tap(app.l10n.materialsTitle);
        await _expectGood(tester, scrolled: true);
      });
    }
  }
}
