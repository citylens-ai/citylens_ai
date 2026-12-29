// Google sign-in (SF-18): the build flag, the button on S-1, the messages, and
// what the Firebase repository does. No Google and no network.

import 'package:citylens_ai/features/auth/auth_fields.dart';
import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/auth/firebase_auth_repository.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/remembered_email.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/daily_route/daily_route_screen.dart';
import 'package:citylens_ai/features/google_sign_in/google_accounts.dart';
import 'package:citylens_ai/features/google_sign_in/google_button.dart';
import 'package:citylens_ai/features/profile/add_password_card.dart';
import 'package:citylens_ai/features/profile/change_password_card.dart';
import 'package:citylens_ai/features/profile/connect_google_card.dart';
import 'package:citylens_ai/features/profile/email_verification_card.dart';
import 'package:citylens_ai/features/report/new_report_screen.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/widgets/notice_box.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fakes/fake_firebase_auth.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show startApp;

final _he = lookupAppLocalizations(const Locale('he'));
final _button = find.byType(GoogleButton);

Future<void> _tapGoogle(WidgetTester tester) async {
  await tester.ensureVisible(_button);
  await tester.pumpAndSettle();
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPhoneFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => setAppLanguage('he'));

  group('the build flag', () {
    test('is off by default', () {
      expect(googleSignInFlag, isFalse);
      expect(isGoogleSignInOn(platform: TargetPlatform.android), isFalse);
    });

    test('works only on Android for now', () {
      bool on(TargetPlatform platform) =>
          isGoogleSignInOn(flag: true, platform: platform);
      expect(on(TargetPlatform.android), isTrue);
      expect(on(TargetPlatform.iOS), isFalse);
    });

    testWidgets('off: nothing about Google on S-1, for any choice', (
      tester,
    ) async {
      for (final role in UserRole.values) {
        chosenRole.value = role;
        await startApp(tester);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.textContaining('Google'), findsNothing);
      }
    });

    testWidgets('on: only for residents', (tester) async {
      for (final role in UserRole.values) {
        chosenRole.value = role;
        await startApp(tester, auth: FakeAuthRepository(googleAvailable: true));
        final isResident = role == UserRole.resident;
        expect(_button, isResident ? findsOneWidget : findsNothing);
        expect(
          find.text(_he.googlePasswordHint),
          isResident ? findsOneWidget : findsNothing,
        );
      }
    });
  });

  group('S-1', () {
    late FakeAuthRepository auth;
    setUp(() => auth = FakeAuthRepository(googleAvailable: true));

    testWidgets('a new Google account is a resident', (tester) async {
      auth.googleEmail = 'new@gmail.com';
      await startApp(tester, auth: auth);
      await _tapGoogle(tester);
      expect(find.byType(NewReportScreen), findsOneWidget);
      expect(auth.roleOf('new@gmail.com'), UserRole.resident);
    });

    testWidgets('the account decides the role, and the message says it', (
      tester,
    ) async {
      auth.googleEmail = 'crew@test.com';
      await startApp(tester, auth: auth);
      await _tapGoogle(tester);
      expect(find.byType(DailyRouteScreen), findsOneWidget);
      expect(find.text(_he.signedInAs('crew')), findsOneWidget);
    });

    testWidgets('the remembered email is not saved and not deleted', (
      tester,
    ) async {
      await rememberEmail('old@test.com');
      auth.googleEmail = 'new@gmail.com';
      await startApp(tester, auth: auth);
      await _tapGoogle(tester);
      expect(await loadRememberedEmail(), 'old@test.com');
    });

    testWidgets('closing the choice: a calm message, and nothing is stuck', (
      tester,
    ) async {
      await startApp(tester, auth: auth);
      await _tapGoogle(tester);
      expect(
        find.widgetWithText(NoticeBox, _he.googleCancelled),
        findsOneWidget,
      );
      expect(find.byType(AuthErrorBanner), findsNothing);
      await _tapGoogle(tester);
      expect(auth.googlePicks, 2);
    });

    for (final failure in [
      AuthFailure.network,
      AuthFailure.googleUnavailable,
      AuthFailure.accountDisabled,
      AuthFailure.accountHasPassword,
    ]) {
      testWidgets('${failure.name}: a clear message, still on S-1', (
        tester,
      ) async {
        auth.failNextWith = failure;
        await startApp(tester, auth: auth);
        await _tapGoogle(tester);
        expect(
          find.widgetWithText(AuthErrorBanner, failure.message(_he)),
          findsOneWidget,
        );
        expect(find.byType(LoginScreen), findsOneWidget);
      });
    }

    for (final language in ['he', 'ar', 'en']) {
      testWidgets('$language: 320x568 at 130% overflows nowhere; on 360x640 '
          'the login button still needs no scrolling', (tester) async {
        setAppLanguage(language);
        final l10n = lookupAppLocalizations(Locale(language));
        await startApp(tester, auth: auth);
        tester.view.physicalSize = const Size(360, 640) * 3;
        await tester.pumpAndSettle();
        final login = find.widgetWithText(FilledButton, l10n.login);
        expect(tester.getRect(login).bottom, lessThan(640 - 48));

        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        await tester.pumpAndSettle();
        await tester.ensureVisible(_button);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('S-12', () {
    const resident = 'resident@test.com';

    Future<FakeAuthRepository> openProfile(
      WidgetTester tester, {
      String email = resident,
      bool available = true,
      bool withGoogle = false,
    }) async {
      final auth = FakeAuthRepository(googleAvailable: available)
        ..googleEmail = withGoogle ? email : null;
      if (withGoogle) {
        await auth.signInWithGoogle(language: 'he');
      } else {
        await auth.signIn(
          email: email,
          password: FakeAuthRepository.testPassword,
          language: 'he',
        );
      }
      await startApp(tester, auth: auth);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(AppRoutes.profile);
      await tester.pumpAndSettle();
      return auth;
    }

    testWidgets('flag off: only "change password", nothing about Google', (
      tester,
    ) async {
      await openProfile(tester, available: false);
      expect(find.byType(ChangePasswordCard), findsOneWidget);
      expect(find.byType(EmailVerificationCard), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);
    });

    testWidgets('flag off, an account that has only Google: no password card '
        'that cannot work', (tester) async {
      await openProfile(
        tester,
        email: 'new@gmail.com',
        available: false,
        withGoogle: true,
      );
      expect(find.byType(ChangePasswordCard), findsNothing);
      expect(find.byType(AddPasswordCard), findsNothing);
    });

    testWidgets('the crew and the manager have no "connect Google"', (
      tester,
    ) async {
      await openProfile(tester, email: 'crew@test.com');
      expect(find.byType(ChangePasswordCard), findsOneWidget);
      expect(find.byType(ConnectGoogleCard), findsNothing);
    });

    Finder inCard(Finder finder) =>
        find.descendant(of: find.byType(ConnectGoogleCard), matching: finder);

    testWidgets('a resident connects Google with the password, and both '
        'work', (tester) async {
      final auth = await openProfile(tester);
      auth.googleEmail = 'other@gmail.com';
      await _tapGoogle(tester);
      expect(find.text(_he.passwordRequired), findsOneWidget);
      expect(auth.googlePicks, 0);

      await tester.enterText(inCard(find.byType(TextFormField)), 'wrong-one');
      await _tapGoogle(tester);
      expect(find.text(_he.authErrorWrongCurrentPassword), findsOneWidget);
      expect(auth.googlePicks, 0);

      await tester.enterText(
        inCard(find.byType(TextFormField)),
        FakeAuthRepository.testPassword,
      );
      await _tapGoogle(tester);
      expect(find.text(_he.googleConnected), findsOneWidget);
      expect(
        auth.isPassword(resident, FakeAuthRepository.testPassword),
        isTrue,
      );
      expect(find.byType(ChangePasswordCard), findsOneWidget);
      expect(_button, findsNothing, reason: 'no disconnect');
    });

    testWidgets('only Google: "add password" instead of "change password"', (
      tester,
    ) async {
      final auth = await openProfile(
        tester,
        email: 'new@gmail.com',
        withGoogle: true,
      );
      expect(find.byType(ChangePasswordCard), findsNothing);
      expect(find.byType(ConnectGoogleCard), findsNothing);
      expect(find.text(_he.emailVerified), findsOneWidget);
      final fields = find.descendant(
        of: find.byType(AddPasswordCard),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'abc123');
      await tester.enterText(fields.at(1), 'abc124');
      await _tapGoogle(tester);
      expect(find.text(_he.passwordsDoNotMatch), findsOneWidget);

      await tester.enterText(fields.at(1), 'abc123');
      auth.googleEmail = 'other@gmail.com';
      await _tapGoogle(tester);
      expect(find.text(_he.googleOtherAccount), findsOneWidget);
      expect(auth.isPassword('new@gmail.com', 'abc123'), isFalse);

      auth.googleEmail = 'new@gmail.com';
      await _tapGoogle(tester);
      expect(find.text(_he.passwordAdded), findsOneWidget);
      expect(auth.isPassword('new@gmail.com', 'abc123'), isTrue);
      expect(find.byType(ChangePasswordCard), findsOneWidget);
      expect(find.text(_he.googleConnected), findsOneWidget);
    });

    for (final language in ['he', 'ar', 'en']) {
      for (final withGoogle in [false, true]) {
        testWidgets('$language, ${withGoogle ? 'only Google' : 'password'}: '
            '320x568 at 130% overflows nowhere', (tester) async {
          setAppLanguage(language);
          await openProfile(
            tester,
            email: withGoogle ? 'new@gmail.com' : resident,
            withGoogle: withGoogle,
          );
          setAppLanguage(language);
          tester.view.physicalSize = const Size(320, 568) * 3;
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          await tester.pumpAndSettle();
          await tester.ensureVisible(_button);
          await tester.pumpAndSettle();
          // Not the guideline: it also counts buttons cut by the scrolling.
          expect(tester.getSize(_button).height, greaterThanOrEqualTo(48));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  test('errors of the Google plugin', () {
    AuthFailure failure(GoogleSignInExceptionCode code, [String? text]) =>
        googleFailureFor(code, text);
    expect(
      failure(GoogleSignInExceptionCode.canceled),
      AuthFailure.googleCancelled,
    );
    expect(
      failure(GoogleSignInExceptionCode.providerConfigurationError),
      AuthFailure.googleUnavailable,
    );
    expect(
      failure(GoogleSignInExceptionCode.clientConfigurationError),
      AuthFailure.googleUnavailable,
    );
    expect(
      failure(GoogleSignInExceptionCode.unknownError, 'A network error'),
      AuthFailure.network,
    );
    expect(
      failure(GoogleSignInExceptionCode.unknownError),
      AuthFailure.unknown,
    );
  });

  group('Firebase repository', () {
    late FakeFirebaseAuth firebase;
    late FakeFirebaseFirestore firestore;
    late FakeGoogleAccounts google;
    late FirebaseAuthRepository repository;

    setUp(() {
      firebase = FakeFirebaseAuth();
      firestore = FakeFirebaseFirestore();
      google = FakeGoogleAccounts();
      repository = FirebaseAuthRepository(
        auth: firebase,
        firestore: firestore,
        google: google,
      );
    });

    Matcher failsWith(AuthFailure failure) => throwsA(
      isA<AuthException>().having((e) => e.failure, 'failure', failure),
    );

    test('a new account gets the document of a resident', () async {
      await repository.signInWithGoogle(language: 'ar');
      final doc = await firestore.doc('users/${firebase.uid}').get();
      expect(doc.data()!.keys, {'email', 'role', 'createdAt', 'language'});
      expect(doc['role'], 'resident');
      expect(doc['language'], 'ar');
    });

    test('an existing account keeps its document', () async {
      final doc = firestore.doc('users/${firebase.uid}');
      await doc.set({'role': 'crew', 'language': 'he'});
      await repository.signInWithGoogle(language: 'ar');
      expect((await doc.get()).data(), {'role': 'crew', 'language': 'he'});
    });

    test('a disabled account: clear after Google, general after a '
        'password', () async {
      firebase.error = FirebaseAuthException(code: 'user-disabled');
      await expectLater(
        repository.signInWithGoogle(language: 'he'),
        failsWith(AuthFailure.accountDisabled),
      );
      expect(google.signOuts, 1, reason: 'the next try asks for an account');
      await expectLater(
        repository.signIn(email: 'a@b.com', password: 'x', language: 'he'),
        failsWith(AuthFailure.invalidCredentials),
      );
    });

    test('Firebase refuses to connect the account by itself', () async {
      firebase.error = FirebaseAuthException(
        code: 'account-exists-with-different-credential',
      );
      await expectLater(
        repository.signInWithGoogle(language: 'he'),
        failsWith(AuthFailure.accountHasPassword),
      );
    });

    test(
      'connecting Google: the password first, then Google is added',
      () async {
        await repository.linkGoogle(currentPassword: 'x');
        expect(firebase.calls, ['check password', 'add google.com']);
      },
    );

    test('connecting Google with a wrong password stops there', () async {
      firebase.error = FirebaseAuthException(code: 'invalid-credential');
      await expectLater(
        repository.linkGoogle(currentPassword: 'x'),
        failsWith(AuthFailure.wrongCurrentPassword),
      );
      expect(firebase.calls, ['check password']);
    });

    test('a Google account of somebody else is refused', () async {
      firebase
        ..failOn = 'add google.com'
        ..error = FirebaseAuthException(code: 'credential-already-in-use');
      await expectLater(
        repository.linkGoogle(currentPassword: 'x'),
        failsWith(AuthFailure.googleInUse),
      );
      expect(google.signOuts, 1);
    });

    test('adding a password: Google first, then the password is added; '
        'nothing is ever removed', () async {
      await repository.addPassword(newPassword: 'abc123');
      expect(firebase.calls, ['check google.com', 'set password', 'reload']);
    });

    test('adding a password with another Google account: Firebase is not '
        'asked at all, because that could change the other account', () async {
      google.id = 'google-2';
      await expectLater(
        repository.addPassword(newPassword: 'abc123'),
        failsWith(AuthFailure.googleOtherAccount),
      );
      expect(firebase.calls, isEmpty);
      expect(google.signOuts, 1);
    });

    test('adding a password: a mismatch found by Firebase stops too', () async {
      firebase.error = FirebaseAuthException(code: 'user-mismatch');
      await expectLater(
        repository.addPassword(newPassword: 'abc123'),
        failsWith(AuthFailure.googleOtherAccount),
      );
      expect(firebase.calls, ['check google.com']);
    });

    test('sign-out reaches both, and Google cannot stop it', () async {
      google.signOutError = StateError('no Play services');
      await repository.signOut();
      expect(google.signOuts, 1);
      expect(firebase.signOuts, 1);
    });

    test('without Google in the build, sign-out works as before', () async {
      final plain = FirebaseAuthRepository(
        auth: firebase,
        firestore: firestore,
      );
      expect(plain.googleAvailable, isFalse);
      await plain.signOut();
      expect(firebase.signOuts, 1);
      expect(google.signOuts, 0);
    });
  });
}
