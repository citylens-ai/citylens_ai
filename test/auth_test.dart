// Tests for the email + password login feature (FR-1, FR-3).

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/auth_validators.dart';
import 'package:citylens_ai/features/auth/remembered_email.dart';
import 'package:citylens_ai/features/auth/role_selection_screen.dart';
import 'package:citylens_ai/features/auth/route_access.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'widget_test.dart'
    show chooseLanguage, logIn, startApp, tapButton, tapText;

/// From S-1, Back leads to S-0 and never into the app.
Future<bool> _backOpensRoleChoice(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
  return find.byType(RoleSelectionScreen).evaluate().isNotEmpty;
}

void main() {
  setUp(() {
    // An empty in-memory "device" for shared_preferences.
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  group('validators', () {
    test('email', () {
      expect(validateEmail(''), EmailError.empty);
      expect(validateEmail('   '), EmailError.empty);
      expect(validateEmail('name'), EmailError.invalid);
      expect(validateEmail('name@mail'), EmailError.invalid);
      expect(validateEmail('na me@mail.com'), EmailError.invalid);
      expect(validateEmail(' Name@Mail.com '), isNull);
    });

    test('email is trimmed and lowercased', () {
      expect(normalizeEmail('  Name@Mail.COM '), 'name@mail.com');
    });

    test('password', () {
      expect(validatePassword(''), PasswordError.empty);
      expect(validatePassword('12345'), PasswordError.tooShort);
      expect(validatePassword('123456'), isNull);
      // On login only "not empty" is checked.
      expect(validatePassword('123', checkLength: false), isNull);
    });
  });

  test('role from Firestore: unknown or missing -> resident', () {
    expect(UserRole.fromName('crew'), UserRole.crew);
    expect(UserRole.fromName('manager'), UserRole.manager);
    expect(UserRole.fromName('admin'), UserRole.resident);
    expect(UserRole.fromName(null), UserRole.resident);
  });

  group('S-1 login', () {
    testWidgets('empty form shows field errors', (tester) async {
      await startApp(tester);
      await tapText(tester, 'כניסה');
      expect(find.text('יש להזין דוא"ל'), findsOneWidget);
      expect(find.text('יש להזין סיסמה'), findsOneWidget);
    });

    testWidgets('wrong password shows an error and stays on S-1', (
      tester,
    ) async {
      await startApp(tester);
      await logIn(tester, 'resident@test.com', password: 'wrong-pass');
      expect(find.text('דוא"ל או סיסמה שגויים'), findsOneWidget);
      expect(find.text('שכחתי סיסמה'), findsOneWidget);
    });

    testWidgets('no network shows a network error', (tester) async {
      final auth = await startApp(tester);
      auth.failNextWith = AuthFailure.network;
      await logIn(tester, 'resident@test.com');
      expect(
        find.text('אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב'),
        findsOneWidget,
      );
    });

    testWidgets('each role opens its own home screen', (tester) async {
      await startApp(tester);
      await logIn(tester, 'crew@test.com');
      expect(find.text('מסלול היום'), findsWidgets); // S-2
    });

    testWidgets('logout returns to S-1 and Back cannot return', (tester) async {
      await startApp(tester);
      await logIn(tester, 'manager@test.com');
      expect(find.text('חדר מצב'), findsOneWidget); // S-8
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, 'התנתקות');
      expect(find.text('שכחתי סיסמה'), findsOneWidget);
      expect(await _backOpensRoleChoice(tester), isTrue);
    });
  });

  group('remember me (FR-1)', () {
    const email = 'resident@test.com';
    final savedAt = DateTime(2026, 12, 1, 8);

    Finder emailField(String text) => find.widgetWithText(TextFormField, text);
    bool isChecked(WidgetTester tester) =>
        tester.widget<Checkbox>(find.byType(Checkbox)).value!;

    Future<void> logOut(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, 'התנתקות');
    }

    test('kept for 30 days, then deleted from the device', () async {
      await rememberEmail(email, now: savedAt);
      final lastMoment = savedAt
          .add(rememberedEmailLifetime)
          .subtract(const Duration(minutes: 1));
      expect(await loadRememberedEmail(now: lastMoment), email);

      final after = savedAt.add(rememberedEmailLifetime);
      expect(await loadRememberedEmail(now: after), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((key) => key.startsWith('remembered_email')),
        isEmpty,
      );
    });

    test('a new login starts the 30 days again', () async {
      await rememberEmail(email, now: savedAt);
      await rememberEmail(email, now: savedAt.add(const Duration(days: 20)));
      final day40 = savedAt.add(const Duration(days: 40));
      expect(await loadRememberedEmail(now: day40), email);
    });

    test('a device clock that was moved back counts as too old', () async {
      await rememberEmail(email, now: savedAt);
      final before = savedAt.subtract(const Duration(days: 1));
      expect(await loadRememberedEmail(now: before), isNull);
    });

    testWidgets('off by default, and then nothing is saved', (tester) async {
      await startApp(tester);
      expect(isChecked(tester), isFalse);
      await logIn(tester, email);
      await logOut(tester);
      expect(emailField(email), findsNothing);
      expect(await loadRememberedEmail(), isNull);
    });

    testWidgets('checked: the email is filled after logout, the password not', (
      tester,
    ) async {
      await startApp(tester);
      await tapText(tester, 'זכור אותי');
      await logIn(tester, email);
      await logOut(tester);
      expect(emailField(email), findsOneWidget);
      expect(isChecked(tester), isTrue);

      final prefs = await SharedPreferences.getInstance();
      final saved = [for (final key in prefs.getKeys()) '${prefs.get(key)}'];
      expect(saved, isNot(contains(FakeAuthRepository.testPassword)));
    });

    testWidgets('a failed login saves nothing', (tester) async {
      await startApp(tester);
      await tapText(tester, 'זכור אותי');
      await logIn(tester, email, password: 'wrong-pass');
      expect(await loadRememberedEmail(), isNull);
    });

    testWidgets('login without the check deletes the saved email', (
      tester,
    ) async {
      await rememberEmail(email);
      await startApp(tester);
      expect(emailField(email), findsOneWidget);
      await tapText(tester, 'זכור אותי'); // uncheck
      await logIn(tester, email);
      expect(await loadRememberedEmail(), isNull);
    });
  });

  test('route access per role (FR-3)', () {
    const resident = UserRole.resident;
    const crew = UserRole.crew;
    const manager = UserRole.manager;
    expect(canOpenRoute(AppRoutes.login, null), isTrue);
    expect(canOpenRoute(AppRoutes.signUp, null), isTrue);
    expect(canOpenRoute(AppRoutes.signUp, resident), isFalse);
    expect(canOpenRoute(AppRoutes.newReport, resident), isTrue);
    // Crew and managers report too (FR-75).
    for (final route in [AppRoutes.newReport, AppRoutes.myReports]) {
      expect(canOpenRoute(route, crew), isTrue);
      expect(canOpenRoute(route, manager), isTrue);
      expect(canOpenRoute(route, null), isFalse);
    }
    expect(canOpenRoute(AppRoutes.dashboard, resident), isFalse);
    // S-9 is only for residents (FR-33).
    expect(canOpenRoute(AppRoutes.villageMap, resident), isTrue);
    for (final role in [crew, manager, null]) {
      expect(canOpenRoute(AppRoutes.villageMap, role), isFalse);
    }
    expect(canOpenRoute(AppRoutes.dashboard, crew), isFalse);
    expect(canOpenRoute(AppRoutes.dashboard, manager), isTrue);
    expect(canOpenRoute(AppRoutes.dailyRoute, resident), isFalse);
    expect(canOpenRoute(AppRoutes.dailyRoute, manager), isTrue);
    // Drive mode (SF-12): closed for everybody in a build without its flag.
    for (final role in [null, ...UserRole.values]) {
      expect(canOpenRoute(AppRoutes.driveMode, role), isFalse);
      expect(canOpenRoute(AppRoutes.detectionsReview, role), isFalse);
    }
    for (final route in [AppRoutes.driveMode, AppRoutes.detectionsReview]) {
      expect(canOpenRoute(route, null, driveMode: true), isFalse);
      expect(canOpenRoute(route, resident, driveMode: true), isFalse);
      expect(canOpenRoute(route, crew, driveMode: true), isTrue);
      expect(canOpenRoute(route, manager, driveMode: true), isTrue);
    }
    expect(canOpenRoute('/no-such-screen', manager), isFalse);
  });

  group('navigation follows the account', () {
    testWidgets('a resident cannot open the ops room by name', (tester) async {
      await startApp(tester);
      await logIn(tester, 'resident@test.com');
      final context = tester.element(find.text('שלח דיווח'));
      Navigator.pushNamed(context, AppRoutes.dashboard);
      await tester.pumpAndSettle();
      expect(find.text('חדר מצב'), findsNothing); // no S-8
      expect(find.text('שלח דיווח'), findsWidgets); // the resident home
    });

    testWidgets('sign-out from outside the drawer returns to S-1', (
      tester,
    ) async {
      final auth = await startApp(tester);
      await logIn(tester, 'resident@test.com');
      await tapText(tester, 'הדיווחים שלי'); // S-7, above "/"
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.text('שכחתי סיסמה'), findsOneWidget);
      expect(await _backOpensRoleChoice(tester), isTrue);
    });

    testWidgets('a role change in the console opens the new home', (
      tester,
    ) async {
      final auth = await startApp(tester);
      await logIn(tester, 'resident@test.com');
      await tapText(tester, 'הדיווחים שלי');
      auth.changeRole('resident@test.com', UserRole.manager);
      await tester.pumpAndSettle();
      expect(find.text('חדר מצב'), findsOneWidget); // S-8
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('drawer keeps "/" below: Back from a section goes home', (
      tester,
    ) async {
      await startApp(tester);
      await logIn(tester, 'manager@test.com');
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, 'מסלול היום');
      expect(find.text('חדר מצב'), findsNothing);
      // S-2 shows the drawer button, so use the system Back.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.text('חדר מצב'), findsOneWidget);
    });
  });

  group('language is saved (FR-2, US-10)', () {
    testWidgets('choosing a language saves it on the device and account', (
      tester,
    ) async {
      final auth = await startApp(tester);
      await logIn(tester, 'resident@test.com');
      await chooseLanguage(tester, 'English');
      expect(auth.languageOf('resident@test.com'), 'en');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('language'), 'en');
    });

    testWidgets('sign-in loads the language saved in the account', (
      tester,
    ) async {
      final auth = await startApp(tester);
      auth.setLanguageOf('crew@test.com', 'ar');
      await logIn(tester, 'crew@test.com');
      expect(find.text('مسار اليوم'), findsWidgets); // S-2 in Arabic
    });

    testWidgets('an account without a language gets the current one', (
      tester,
    ) async {
      final auth = await startApp(tester);
      await chooseLanguage(tester, 'English');
      await logIn(tester, 'manager@test.com', loginLabel: 'Log in');
      expect(auth.languageOf('manager@test.com'), 'en');
    });

    testWidgets('a new account gets its language when it is created', (
      tester,
    ) async {
      // The fake signs the user in before users/{uid} exists, like Firebase.
      final auth = await startApp(tester);
      await chooseLanguage(tester, 'English');
      await tapText(tester, 'No account? Sign up');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'new@mail.com');
      await tester.enterText(fields.at(1), 'abc123');
      await tester.enterText(fields.at(2), 'abc123');
      await tapButton(tester, 'Create account');

      expect(auth.languageOf('new@mail.com'), 'en');
      // No update was sent to the document before it existed.
      expect(auth.failedLanguageUpdates, 0);

      // A later change is still saved with an update.
      await chooseLanguage(tester, 'العربية');
      expect(auth.languageOf('new@mail.com'), 'ar');
      expect(auth.failedLanguageUpdates, 0);
    });

    test('the device language is loaded at start', () async {
      SharedPreferences.setMockInitialValues({'language': 'ar'});
      await loadSavedLanguage();
      expect(appLocale.value, const Locale('ar'));
    });

    test('an unknown saved value keeps Hebrew', () async {
      SharedPreferences.setMockInitialValues({'language': 'xx'});
      await loadSavedLanguage();
      expect(appLocale.value, const Locale('he'));
    });
  });

  group('sign-up', () {
    Future<void> openSignUp(WidgetTester tester) =>
        tapText(tester, 'אין לך חשבון? הרשמה');

    Future<void> fill(
      WidgetTester tester,
      String email,
      String password,
      String confirm,
    ) async {
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), email);
      await tester.enterText(fields.at(1), password);
      await tester.enterText(fields.at(2), confirm);
      await tapButton(tester, 'יצירת חשבון');
    }

    testWidgets('new account is a resident and opens S-6', (tester) async {
      final auth = await startApp(tester);
      await openSignUp(tester);
      await fill(tester, 'New@Mail.com', 'abc123', 'abc123');
      expect(auth.roleOf('new@mail.com'), UserRole.resident);
      expect(find.text('שלח דיווח'), findsOneWidget); // S-6 New report
      // The sign-up screen is gone: no Back arrow to it.
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('short password and mismatch are caught', (tester) async {
      await startApp(tester);
      await openSignUp(tester);
      await fill(tester, 'a@b.com', '123', '456');
      expect(find.text('הסיסמה צריכה להכיל לפחות 6 תווים'), findsOneWidget);
      expect(find.text('הסיסמאות אינן תואמות'), findsOneWidget);
    });

    testWidgets('existing email shows an error', (tester) async {
      await startApp(tester);
      await openSignUp(tester);
      await fill(tester, 'crew@test.com', 'abc123', 'abc123');
      expect(find.text('כבר קיים חשבון עם הדוא"ל הזה'), findsOneWidget);
    });
  });

  testWidgets('forgot password sends a reset link', (tester) async {
    final auth = await startApp(tester);
    await tester.enterText(
      find.byType(TextFormField).first,
      'resident@test.com',
    );
    await tapText(tester, 'שכחתי סיסמה');
    expect(find.text('איפוס סיסמה'), findsOneWidget);
    await tapText(tester, 'שלח קישור');
    expect(auth.resetRequests, ['resident@test.com']);
    expect(
      find.text('אם קיים חשבון עם הדוא"ל הזה, נשלח אליו קישור לאיפוס'),
      findsOneWidget,
    );
  });
}
