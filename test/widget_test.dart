import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/report.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';
import 'package:citylens_ai/widgets/task_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';

/// Starts the app on a phone-size screen with text scaled to [textScale].
/// Returns the fake login backend, so a test can inspect it.
Future<FakeAuthRepository> startApp(
  WidgetTester tester, {
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final auth = FakeAuthRepository();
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

/// Visits every screen. Any layout overflow fails the test.
Future<void> visitAllScreens(WidgetTester tester, Map<String, String> t) async {
  // Crew: S-2 -> S-5 -> back -> S-3 -> S-4 -> S-2
  await logIn(tester, 'crew@test.com', loginLabel: t['login']!);
  expect(find.text(t['dailyRoute']!), findsWidgets);
  // The cards are below the map; at 130% the first one may be off screen.
  await tester.ensureVisible(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  expect(find.text(t['taskDetails']!), findsOneWidget);
  await goBack(tester);
  await tapText(tester, t['startDrive']!);
  await tapText(tester, t['endDrive']!);
  // Confirmation dialog: its "End drive" button is the last match.
  await tester.tap(find.text(t['endDrive']!).last);
  await tester.pumpAndSettle();
  expect(find.text(t['oneOfThree']!), findsOneWidget);
  await tapText(tester, t['next']!);
  expect(find.text(t['twoOfThree']!), findsOneWidget);
  await tapText(tester, t['finish']!);
  expect(find.text(t['startDrive']!), findsOneWidget);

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
  'startDrive': 'התחל נסיעה',
  'endDrive': 'סיום נסיעה',
  'oneOfThree': '1 מתוך 3',
  'twoOfThree': '2 מתוך 3',
  'next': 'הממצא הבא',
  'finish': 'סיום וחזרה למסלול',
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
  'startDrive': 'ابدأ القيادة',
  'endDrive': 'إنهاء القيادة',
  'oneOfThree': '1 من 3',
  'twoOfThree': '2 من 3',
  'next': 'الاكتشاف التالي',
  'finish': 'إنهاء والعودة إلى المسار',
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
  'startDrive': 'Start drive',
  'endDrive': 'End drive',
  'oneOfThree': '1 of 3',
  'twoOfThree': '2 of 3',
  'next': 'Next detection',
  'finish': 'Finish and return to route',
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

  testWidgets('S-7 is read-only in Sprint 01: no edit or delete menu', (
    tester,
  ) async {
    await openMyReports(tester);
    expect(find.text('עדיין אין לך דיווחים.'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  // S-7 has no entry to edit mode until M4 (FR-31); the view stays tested.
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

  testWidgets('End drive asks first: Cancel stays on S-3', (tester) async {
    await startApp(tester);
    await logIn(tester, 'crew@test.com');
    await tapText(tester, 'התחל נסיעה');

    await tapText(tester, 'סיום נסיעה');
    expect(find.text('לסיים את הנסיעה?'), findsOneWidget);
    await tapText(tester, 'ביטול');
    expect(find.text('מצב נסיעה'), findsOneWidget); // still on S-3

    // The AppBar back arrow asks too.
    await goBack(tester);
    expect(find.text('לסיים את הנסיעה?'), findsOneWidget);
    await tapText(tester, 'ביטול');
    expect(find.text('מצב נסיעה'), findsOneWidget);
  });
}
