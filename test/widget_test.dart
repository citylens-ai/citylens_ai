import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/features/drive_mode/findings_screen.dart';
import 'package:citylens_ai/features/drive_mode/drive_mode_screen.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'my_reports_test.dart' show issue;

/// Starts the app on a phone-size screen with text scaled to [textScale].
/// Returns the fake login backend, so a test can inspect it.
Future<FakeAuthRepository> startApp(
  WidgetTester tester, {
  double textScale = 1.0,
  FakeAuthRepository? auth,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  auth ??= FakeAuthRepository();
  // S-2 shows the open issues of this repository (SF-4); S-5 finds them by id.
  final issues = FakeIssueRepository();
  mockRouteIssues.forEach(issues.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: auth,
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

/// Fills the S-1 form and taps the login button labelled [loginLabel].
/// The test accounts are `resident@test.com`, `crew@test.com` and
/// `manager@test.com` (see FakeAuthRepository).
Future<void> logIn(
  WidgetTester tester,
  String email, {
  String password = FakeAuthRepository.testPassword,
  String loginLabel = 'כניסה',
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tapText(tester, loginLabel);
}

Future<void> tapText(WidgetTester tester, String text) async {
  // ListView builds only what is on screen, so scroll until the text exists.
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// Taps the main button called [label], also when a title has the same text.
Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Opens the language menu and picks the language called [nativeName].
Future<void> chooseLanguage(WidgetTester tester, String nativeName) async {
  await tester.tap(find.byType(LanguageMenuButton).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(nativeName).last);
  await tester.pumpAndSettle();
}

/// Taps the AppBar back arrow (material_ui's BackButton).
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

/// Visits every screen a user can open. Any layout overflow fails the test.
/// S-3 and S-4 are closed until Sprint 2: see prototype_screens_test.dart.
Future<void> visitAllScreens(WidgetTester tester, Map<String, String> t) async {
  // Crew: S-2 -> S-5 -> back
  await logIn(tester, 'crew@test.com', loginLabel: t['login']!);
  expect(find.text(t['dailyRoute']!), findsWidgets);
  // The cards are below the map; at 130% the first one may be off screen.
  await tester.ensureVisible(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  expect(find.text(t['taskDetails']!), findsOneWidget);
  await goBack(tester);
  expect(find.text(t['dailyRoute']!), findsWidgets);

  // Log out through the Drawer.
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  await tapText(tester, t['logout']!);

  // Resident: S-6 -> S-7 -> S-6 (the full S-6 flow: new_report_test.dart)
  await logIn(tester, 'resident@test.com', loginLabel: t['login']!);
  expect(find.text(t['sendReport']!), findsOneWidget); // disabled: no photo
  await tapText(tester, t['myReports']!);
  expect(find.text(t['myReports']!), findsWidgets);
  await tapText(tester, t['newReport']!); // "+ New report" returns to S-6
  expect(find.text(t['sendReport']!), findsOneWidget);

  // Manager: S-8
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  await tapText(tester, t['logout']!);
  await logIn(tester, 'manager@test.com', loginLabel: t['login']!);
  expect(find.text(t['dashboard']!), findsOneWidget);

  // The drawer shows the role that came from the account.
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
  expect(find.text(t['manager']!), findsOneWidget);
}

const hebrew = {
  'login': 'כניסה',
  'crew': 'צוות',
  'resident': 'תושב',
  'manager': 'מנהל',
  'dailyRoute': 'מסלול היום',
  'taskDetails': 'פרטי משימה',
  'logout': 'התנתקות',
  'sendReport': 'שלח דיווח',
  'myReports': 'הדיווחים שלי',
  'newReport': 'דיווח חדש',
  'dashboard': 'חדר מצב',
};

const arabic = {
  'login': 'دخول',
  'crew': 'طاقم',
  'resident': 'ساكن',
  'manager': 'مدير',
  'dailyRoute': 'مسار اليوم',
  'taskDetails': 'تفاصيل المهمة',
  'logout': 'تسجيل الخروج',
  'sendReport': 'أرسل البلاغ',
  'myReports': 'بلاغاتي',
  'newReport': 'بلاغ جديد',
  'dashboard': 'غرفة العمليات',
};

const english = {
  'login': 'Log in',
  'crew': 'Crew',
  'resident': 'Resident',
  'manager': 'Manager',
  'dailyRoute': "Today's route",
  'taskDetails': 'Task details',
  'logout': 'Log out',
  'sendReport': 'Send report',
  'myReports': 'My reports',
  'newReport': 'New report',
  'dashboard': 'Ops room',
};

/// Logs in as resident (Hebrew) and opens S-7 My reports.
Future<void> openMyReports(WidgetTester tester) async {
  await startApp(tester);
  await logIn(tester, 'resident@test.com');
  await tapText(tester, 'הדיווחים שלי');
}

/// The enabled state of the button that shows [label] (any button type).
bool isButtonEnabled(WidgetTester tester, String label) {
  final button = find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  return tester.widget<ButtonStyleButton>(button.first).enabled;
}

void main() {
  setUp(() {
    // An empty in-memory "device" for shared_preferences.
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  testWidgets('App starts on the login screen, right-to-left', (tester) async {
    await startApp(tester);
    expect(find.text('CityLens AI'), findsWidgets);
    expect(find.text('שכחתי סיסמה'), findsOneWidget);
    final direction = Directionality.of(tester.element(find.text('כניסה')));
    expect(direction, TextDirection.rtl);
  });

  testWidgets('Language menu switches all texts at once', (tester) async {
    await startApp(tester);
    await chooseLanguage(tester, 'العربية');
    expect(find.text('نسيت كلمة المرور؟'), findsOneWidget);
    expect(find.text('שכחתי סיסמה'), findsNothing);
  });

  testWidgets('All screens in Hebrew at 130% text', (tester) async {
    await startApp(tester, textScale: 1.3);
    await visitAllScreens(tester, hebrew);
  });

  testWidgets('All screens in Arabic at 130% text', (tester) async {
    await startApp(tester, textScale: 1.3);
    await chooseLanguage(tester, 'العربية');
    await visitAllScreens(tester, arabic);
  });

  testWidgets('English is left-to-right', (tester) async {
    await startApp(tester);
    await chooseLanguage(tester, 'English');
    expect(find.text('Forgot password?'), findsOneWidget);
    final direction = Directionality.of(tester.element(find.text('Log in')));
    expect(direction, TextDirection.ltr);
  });

  testWidgets('All screens in English at 130% text', (tester) async {
    await startApp(tester, textScale: 1.3);
    await chooseLanguage(tester, 'English');
    await visitAllScreens(tester, english);
  });

  testWidgets('S-7 without reports has nothing to edit or delete', (
    tester,
  ) async {
    await openMyReports(tester);
    expect(find.text('עדיין אין לך דיווחים.'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.text('עריכה'), findsNothing);
  });

  // From S-7, with a changed type and errors: test/edit_report_test.dart.
  testWidgets('S-6 edit mode: Save only after a change', (tester) async {
    await startApp(tester);
    await logIn(tester, 'resident@test.com');
    final report = Report(
      id: 'r3',
      userId: 'resident@test.com',
      issueId: 'i3',
      photoId: 'p3',
      type: IssueType.waste,
      description: 'שקיות זבל ליד הפח הירוק',
      createdAt: DateTime(2026, 12, 10),
    );
    final reports =
        tester.widget<CityLensApp>(find.byType(CityLensApp)).reportRepository!
            as FakeReportRepository;
    reports
      ..issues.put(issue('i3', type: IssueType.waste))
      ..putReport(report);
    Navigator.pushNamed(
      tester.element(find.text('שלח דיווח')),
      AppRoutes.newReport,
      arguments: report,
    );
    await tester.pumpAndSettle();

    expect(find.text('עריכת דיווח'), findsOneWidget);
    // Nothing changed yet -> Save is disabled.
    expect(isButtonEnabled(tester, 'שמור שינויים'), isFalse);
    // Only spaces added -> still "no change" (trimmed).
    await tester.enterText(find.byType(TextField), 'שקיות זבל ליד הפח הירוק  ');
    await tester.pump();
    expect(isButtonEnabled(tester, 'שמור שינויים'), isFalse);

    // The description is limited to 120 characters (PRD FR-5, FR-31).
    expect(Report.maxDescriptionLength, 120);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, Report.maxDescriptionLength);
    await tester.enterText(find.byType(TextField), 'א' * 150);
    await tester.pump();
    expect(field.controller!.text.length, Report.maxDescriptionLength);
    expect(find.text('120/120'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'שקיות זבל ופסולת בניין');
    await tester.pump();
    expect(isButtonEnabled(tester, 'שמור שינויים'), isTrue);

    // Save closes the edit view and returns to S-6.
    await tapText(tester, 'שמור שינויים');
    expect(find.text('עריכת דיווח'), findsNothing);
    expect(find.text('שלח דיווח'), findsOneWidget);
  });

  testWidgets('without the build flag nobody can reach S-3 or S-4 (SF-12)', (
    tester,
  ) async {
    await startApp(tester);
    for (final (email, home) in [
      ('crew@test.com', 'מסלול היום'),
      ('manager@test.com', 'חדר מצב'),
    ]) {
      await logIn(tester, email);
      expect(find.text(home), findsWidgets);
      expect(find.text('התחל נסיעה'), findsNothing); // no button

      for (final route in [AppRoutes.driveMode, AppRoutes.detectionsReview]) {
        Navigator.pushNamed(tester.element(find.text(home).first), route);
        await tester.pumpAndSettle();
        expect(find.byType(DriveModeScreen), findsNothing);
        expect(find.byType(FindingsScreen), findsNothing);
        expect(find.text(home), findsWidgets); // the home screen instead
      }

      await tester.tap(find.byIcon(Icons.menu).last);
      await tester.pumpAndSettle();
      expect(find.text('מצב נסיעה'), findsNothing); // not in the menu
      await tapText(tester, 'התנתקות');
    }
  });
}
