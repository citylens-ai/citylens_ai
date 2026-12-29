// Email verification in the personal area (FR-72): the button, the wait
// between two emails, and the refresh when the user comes back to the app.

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/auth/auth_controller.dart';
import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/profile/email_verification_card.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';

const _email = 'resident@test.com';
final _he = lookupAppLocalizations(const Locale('he'));

late FakeAuthRepository _auth;
late DateTime _now;

/// Starts the app signed in as [_email], on S-12.
Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await _auth.signIn(
    email: _email,
    password: FakeAuthRepository.testPassword,
    language: 'he',
  );
  final issues = FakeIssueRepository();
  await tester.pumpWidget(
    CityLensApp(
      authRepository: _auth,
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
      clock: () => _now,
    ),
  );
  await tester.pumpAndSettle();
  await _openProfile(tester);
}

Future<void> _openProfile(WidgetTester tester) async {
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushNamed('/profile');
  await tester.pumpAndSettle();
}

/// Lets [time] pass, on the clock and in the timers.
Future<void> _wait(WidgetTester tester, Duration time) async {
  _now = _now.add(time);
  await tester.pump(time);
}

Finder _button(String label) => find.widgetWithText(SecondaryButton, label);

Future<void> _send(WidgetTester tester) async {
  final button = _button(_he.verifyEmailButton);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
  await tester.pump();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
    _auth = FakeAuthRepository();
    _now = DateTime(2026, 12, 29, 10);
  });

  testWidgets('sends an email, then the button counts down one minute', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text(_he.verifyEmailSent), findsNothing);
    await _send(tester);
    expect(_auth.verificationEmails, 1);
    expect(find.text(_he.verifyEmailSent), findsOneWidget);

    final waiting = _button(_he.verifyEmailWait(60));
    expect(tester.widget<SecondaryButton>(waiting).onPressed, isNull);
    await _wait(tester, const Duration(seconds: 1));
    expect(_button(_he.verifyEmailWait(59)), findsOneWidget);

    await _wait(tester, const Duration(seconds: 59));
    await _send(tester);
    expect(_auth.verificationEmails, 2);
  });

  testWidgets('leaving the screen does not end the wait', (tester) async {
    await _open(tester);
    await _send(tester);
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    _now = _now.add(const Duration(seconds: 20));
    await _openProfile(tester);
    expect(_button(_he.verifyEmailWait(40)), findsOneWidget);
  });

  testWidgets('another account does not wait', (tester) async {
    await _open(tester);
    await _send(tester);
    await _auth.signOut();
    await _auth.signIn(
      email: 'crew@test.com',
      password: FakeAuthRepository.testPassword,
      language: 'he',
    );
    await tester.pumpAndSettle();
    await _openProfile(tester);
    expect(_button(_he.verifyEmailButton), findsOneWidget);
  });

  testWidgets('a failed email: a message, and no wait', (tester) async {
    await _open(tester);
    _auth.failNextWith = AuthFailure.network;
    await _send(tester);
    expect(find.text(_he.authErrorNetwork), findsOneWidget);
    await _send(tester);
    expect(_auth.verificationEmails, 1);
    expect(find.text(_he.authErrorNetwork), findsNothing);
  });

  testWidgets('verified in the browser: known when the user comes back', (
    tester,
  ) async {
    await _open(tester);
    await _send(tester);
    _auth.openedLinks.add(_email);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(find.text(_he.emailVerified), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text(_he.emailVerified), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmailVerificationCard),
        matching: find.byType(SecondaryButton),
      ),
      findsNothing,
    );
  });

  testWidgets('verified before the screen opened: known at once', (
    tester,
  ) async {
    _auth.openedLinks.add(_email);
    await _open(tester);
    expect(find.text(_he.emailVerified), findsOneWidget);
  });

  testWidgets('no connection when coming back: nothing is shown or lost', (
    tester,
  ) async {
    await _open(tester);
    _auth.failNextWith = AuthFailure.network;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(_auth.failNextWith, isNull, reason: 'it was asked');
    expect(find.text(_he.authErrorNetwork), findsNothing);
    expect(_button(_he.verifyEmailButton), findsOneWidget);
  });

  test('a clock that was moved back does not make the wait longer', () async {
    final controller = AuthController(_auth, clock: () => _now);
    addTearDown(controller.dispose);
    await controller.sendEmailVerification(language: 'he');
    expect(controller.verificationWait, AuthController.verificationInterval);
    _now = _now.subtract(const Duration(days: 1));
    expect(controller.verificationWait, Duration.zero);
  });
}
