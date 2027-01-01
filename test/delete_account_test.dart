// SF-25, deleting the account: S-12, S-15, the order of the steps in Firestore
// and Firebase Auth, and what is deleted on the phone.

import 'dart:async';
import 'dart:io';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/auth/auth_controller.dart';
import 'package:citylens_ai/features/auth/auth_fields.dart';
import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/firebase_auth_repository.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/remembered_email.dart';
import 'package:citylens_ai/features/auth/route_access.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/delete_account/delete_account_screen.dart';
import 'package:citylens_ai/features/delete_account/phone_cleanup.dart';
import 'package:citylens_ai/features/drive_mode/drive_store.dart';
import 'package:citylens_ai/features/google_sign_in/google_button.dart';
import 'package:citylens_ai/features/profile/profile_screen.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/report/unsent_report_store.dart';
import 'package:citylens_ai/features/status_news/seen_status_store.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/routes.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable, startApp;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_auth_server.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _resident = 'resident@test.com';
const _password = FakeAuthRepository.testPassword;

NewReport _report(String userId, String id) => NewReport(
  ids: ReportIds(reportId: 'r-$id', issueId: 'i-$id', photoId: 'p-$id'),
  userId: userId,
  type: IssueType.pothole,
  severity: 3,
  lat: 32.7,
  lng: 35.5,
  description: 'text',
  descriptionHe: '',
  descriptionAr: '',
  classificationPending: false,
  jpeg: Uint8List(50),
);

/// The fake does not know this one call. Nothing waits in it.
class _Firestore extends FakeFirebaseFirestore {
  Exception? pendingError;

  @override
  Future<void> waitForPendingWrites() async {
    if (pendingError case final error?) throw error;
  }
}

void main() {
  late FakeAuthRepository auth;
  late AppLocalizations l10n;
  late Directory phone;
  late UnsentReportStore unsent;
  late PhoneCleanup cleanup;
  late int cleared;

  setUpAll(mockMapCache);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthRepository();
    phone = Directory.systemTemp.createTempSync('citylens_delete');
    unsent = UnsentReportStore(privateFolder: () async => phone);
    cleared = 0;
    cleanup = PhoneCleanup(
      unsent: unsent,
      drive: DriveFileStore(privateFolder: () async => phone),
      clearDatabase: () async => cleared++,
    );
  });
  tearDown(() => phone.deleteSync(recursive: true));

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester tester) async {
    tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.profileTitle));
    await tester.pumpAndSettle();
  }

  /// Logs in and opens S-12. The real files of a phone do not work inside
  /// testWidgets, so the screens run without [cleanup] unless it is given.
  Future<void> open(
    WidgetTester tester, {
    String email = _resident,
    String language = 'he',
    Size size = const Size(360, 780),
    double textScale = 1,
    PhoneCleanup? phoneCleanup,
  }) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = size * 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    setAppLanguage(language);
    l10n = lookupAppLocalizations(Locale(language));
    final issues = FakeIssueRepository();
    await tester.pumpWidget(
      CityLensApp(
        authRepository: auth,
        issueRepository: issues,
        photoProcessor: FakePhotoProcessor(),
        reportRepository: FakeReportRepository(issues: issues),
        locationService: FakeLocationService(),
        phoneCleanup: phoneCleanup,
      ),
    );
    await tester.pumpAndSettle();
    await logIn(tester, email, loginLabel: l10n.login);
    await openProfile(tester);
  }

  Future<void> openDelete(WidgetTester tester) async {
    await tapOn(tester, find.text(l10n.deleteAccountOpen));
    expect(find.byType(DeleteAccountScreen), findsOneWidget);
  }

  Future<void> submit(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(PasswordField), password);
    await tapOn(tester, find.text(l10n.deleteAccountButton));
  }

  // First: after the phone fonts are loaded the measured contrast is lower
  // than the real one.
  group('contrast', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('${mode.name}: S-12 and S-15 are readable', (tester) async {
        setAppLanguage('he');
        l10n = lookupAppLocalizations(const Locale('he'));
        await startApp(tester, mode, auth: auth);
        await logIn(tester, _resident);
        await openProfile(tester);
        await openDelete(tester);
        await expectReadable(tester, 'S-15');
        await submit(tester, 'wrong-one');
        await expectReadable(tester, 'S-15, wrong password');
        await submit(tester, _password);
        expect(find.text(l10n.deleteAccountConfirm), findsOneWidget);
        await expectReadable(tester, 'the last question');
      });

      testWidgets('${mode.name}: the text for the staff is readable', (
        tester,
      ) async {
        setAppLanguage('he');
        l10n = lookupAppLocalizations(const Locale('he'));
        await startApp(tester, mode, auth: auth);
        await logIn(tester, 'crew@test.com');
        await openProfile(tester);
        await tester.ensureVisible(
          find.text(l10n.staffAccountClosedByManagement),
        );
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-12 of a worker');
      });
    }
  });

  group('screens', () {
    setUpAll(loadPhoneFonts);

    testWidgets('the whole way: password, last question, signed out', (
      tester,
    ) async {
      await open(tester);
      await openDelete(tester);
      await submit(tester, _password);
      expect(auth.deletedAccounts, isEmpty);
      await tapOn(tester, find.text(l10n.deleteAccountConfirm));
      expect(auth.deletedAccounts, [_resident]);
      expect(find.byType(DeleteAccountScreen), findsNothing);
      expect(find.byType(ProfileScreen), findsNothing);
      expect(find.text(l10n.accountDeleted), findsOneWidget);
    });

    testWidgets('a wrong password asks nothing and deletes nothing', (
      tester,
    ) async {
      await open(tester);
      await openDelete(tester);
      await submit(tester, 'wrong-one');
      expect(find.text(l10n.authErrorWrongCurrentPassword), findsOneWidget);
      expect(find.text(l10n.deleteAccountConfirmTitle), findsNothing);
      expect(auth.deletedAccounts, isEmpty);
    });

    testWidgets('an empty password does not ask the server', (tester) async {
      await open(tester);
      await openDelete(tester);
      await submit(tester, '');
      expect(auth.identityChecks, 0);
    });

    testWidgets('cancel at the last question deletes nothing', (tester) async {
      await open(tester);
      await openDelete(tester);
      await submit(tester, _password);
      await tapOn(tester, find.text(l10n.cancel));
      expect(auth.deletedAccounts, isEmpty);
      expect(find.byType(DeleteAccountScreen), findsOneWidget);
    });

    testWidgets('without a connection nothing is deleted', (tester) async {
      await open(tester);
      await openDelete(tester);
      auth.failNextWith = AuthFailure.network;
      await submit(tester, _password);
      expect(find.text(l10n.authErrorNetwork), findsOneWidget);
      expect(auth.deletedAccounts, isEmpty);
    });

    testWidgets('a deletion that broke in the middle can be done again', (
      tester,
    ) async {
      auth.breakNextDeletion = true;
      await open(tester);
      await openDelete(tester);
      await submit(tester, _password);
      await tapOn(tester, find.text(l10n.deleteAccountConfirm));
      expect(find.text(l10n.deletionUnfinished), findsOneWidget);
      expect(find.text(l10n.accountDeleted), findsNothing);

      // Also after leaving the screen: S-12 says that it is not finished.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(l10n.deletionUnfinished), findsOneWidget);
      await openDelete(tester);
      await submit(tester, _password);
      await tapOn(tester, find.text(l10n.deleteAccountConfirm));
      expect(auth.deletedAccounts, [_resident]);
    });

    testWidgets('an earlier deletion that did finish counts as done', (
      tester,
    ) async {
      await open(tester);
      await openDelete(tester);
      auth.alreadyDeleted = true;
      await submit(tester, _password);
      expect(find.text(l10n.deleteAccountConfirmTitle), findsNothing);
      expect(find.byType(DeleteAccountScreen), findsNothing);
      expect(find.text(l10n.accountDeleted), findsOneWidget);
    });

    testWidgets('an account with only Google picks Google again', (
      tester,
    ) async {
      auth = FakeAuthRepository(googleAvailable: true)
        ..googleEmail = 'new@gmail.com';
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      setAppLanguage('he');
      l10n = lookupAppLocalizations(const Locale('he'));
      await startApp(tester, ThemeMode.light, auth: auth);
      await tapOn(tester, find.byType(GoogleButton));
      await openProfile(tester);
      await openDelete(tester);
      expect(find.byType(PasswordField), findsNothing);

      auth.googleEmail = 'other@gmail.com';
      await tapOn(tester, find.byType(GoogleButton));
      expect(find.text(l10n.googleOtherAccount), findsOneWidget);
      auth.googleEmail = 'new@gmail.com';
      await tapOn(tester, find.byType(GoogleButton));
      await tapOn(tester, find.text(l10n.deleteAccountConfirm));
      expect(auth.deletedAccounts, ['new@gmail.com']);
    });

    for (final email in ['crew@test.com', 'manager@test.com']) {
      testWidgets('$email reads that the management closes it', (tester) async {
        await open(tester, email: email);
        expect(find.text(l10n.staffAccountClosedByManagement), findsOneWidget);
        expect(find.text(l10n.deleteAccountOpen), findsNothing);
        final context = tester.element(find.byType(ProfileScreen));
        expect(AuthScope.read(context).user?.role, isNot(UserRole.resident));
        Navigator.pushNamed(context, AppRoutes.deleteAccount).ignore();
        await tester.pumpAndSettle();
        expect(find.byType(DeleteAccountScreen), findsNothing);
      });
    }

    for (final language in ['he', 'ar', 'en']) {
      testWidgets('$language: a small phone with 130% text', (tester) async {
        await open(
          tester,
          language: language,
          size: const Size(320, 568),
          textScale: 1.3,
        );
        await openDelete(tester);
        expect(tester.takeException(), isNull);
        final button = find.widgetWithText(
          FilledButton,
          l10n.deleteAccountButton,
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        await submit(tester, _password);
        expect(tester.takeException(), isNull);
        final confirm = find.widgetWithText(
          TextButton,
          l10n.deleteAccountConfirm,
        );
        expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
      });
    }
  });

  test('only a resident may open S-15', () {
    expect(canOpenRoute(AppRoutes.deleteAccount, UserRole.resident), isTrue);
    for (final role in [UserRole.crew, UserRole.manager, null]) {
      expect(canOpenRoute(AppRoutes.deleteAccount, role), isFalse);
    }
  });

  group('the steps on the server', () {
    late _Firestore db;
    late FakeAuthServer server;
    late FirebaseAuthRepository repository;
    const email = 'someone@example.com';

    setUp(() async {
      db = _Firestore();
      server = FakeAuthServer()..add(email, 'right-one', uid: 'me');
      repository = FirebaseAuthRepository(
        auth: FakeServerAuth(server),
        firestore: db,
      );
      await db.doc('users/me').set({'role': 'resident', 'email': email});
      for (var i = 0; i < 25; i++) {
        await db.doc('reports/mine-$i').set({
          'userId': 'me',
          'issueId': 'i-$i',
          'type': 'waste',
          'description': i == 0 ? '' : 'my text $i',
        });
        await db.doc('users/me/seenIssues/s-$i').set({'day': 'today'});
      }
      await db.doc('reports/other').set({
        'userId': 'other',
        'description': 'not mine',
      });
      await db.doc('issues/i-1').set({'reportersCount': 2});
      await db.doc('issues/i-1/reporters/me').set({'reportId': 'mine-1'});
      await db.doc('photos/p-1').set({'takenBy': 'me'});
      await repository.signIn(
        email: email,
        password: 'right-one',
        language: 'he',
      );
    });

    Future<void> delete() async {
      await repository.confirmIdentity(currentPassword: 'right-one');
      await repository.deleteAccount();
    }

    Matcher failsWith(AuthFailure failure) => throwsA(
      isA<AuthException>().having((e) => e.failure, 'failure', failure),
    );

    Future<void> expectNoData() async {
      expect((await db.doc('users/me').get()).exists, isFalse);
      expect((await db.collection('users/me/seenIssues').get()).docs, isEmpty);
      final mine = await db
          .collection('reports')
          .where('userId', isEqualTo: 'me')
          .get();
      expect(mine.docs, hasLength(25));
      for (final report in mine.docs) {
        expect(report['description'], '');
        expect(report['type'], 'waste');
      }
    }

    test('deletes the account and keeps what the village needs', () async {
      await delete();
      expect(server.accounts, isEmpty);
      await expectNoData();
      expect((await db.doc('reports/other').get())['description'], 'not mine');
      expect((await db.doc('issues/i-1').get())['reportersCount'], 2);
      expect((await db.doc('issues/i-1/reporters/me').get()).exists, isTrue);
      expect((await db.doc('photos/p-1').get()).exists, isTrue);
    });

    test('the account goes last, and a second try finishes', () async {
      server.errors['delete'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      await expectLater(delete(), failsWith(AuthFailure.deletionUnfinished));
      expect(server.accounts, contains(email));
      await expectNoData();
      server.errors.clear();
      await delete();
      expect(server.accounts, isEmpty);
    });

    test('after a broken deletion the user can sign in again', () async {
      server.errors['delete'] = FirebaseAuthException(
        code: 'network-request-failed',
      );
      await expectLater(delete(), failsWith(AuthFailure.deletionUnfinished));
      server.errors.clear();
      await repository.signOut();
      await repository.signIn(
        email: email,
        password: 'right-one',
        language: 'ar',
      );
      final user = await db.doc('users/me').get();
      expect(user['role'], 'resident');
      await delete();
      expect(server.accounts, isEmpty);
      await expectNoData();
    });

    test('a wrong password, and no check at all, delete nothing', () async {
      await expectLater(
        repository.confirmIdentity(currentPassword: 'wrong'),
        failsWith(AuthFailure.wrongCurrentPassword),
      );
      await expectLater(
        repository.deleteAccount(),
        failsWith(AuthFailure.identityExpired),
      );
      expect((await db.doc('users/me').get()).exists, isTrue);
      expect(server.accounts, contains(email));
    });

    test('without an answer to waiting changes nothing is deleted', () async {
      db.pendingError = TimeoutException('offline');
      await expectLater(delete(), failsWith(AuthFailure.network));
      expect((await db.doc('users/me').get()).exists, isTrue);
      expect(
        (await db.doc('reports/mine-1').get())['description'],
        'my text 1',
      );
      expect(server.accounts, contains(email));
    });

    test('one check is good for one deletion', () async {
      server.errors['delete'] = FirebaseAuthException(code: 'unknown');
      await expectLater(delete(), failsWith(AuthFailure.deletionUnfinished));
      await expectLater(
        repository.deleteAccount(),
        failsWith(AuthFailure.identityExpired),
      );
    });

    for (final role in ['crew', 'manager']) {
      test('a $role is refused and nothing changes', () async {
        await db.doc('users/me').update({'role': role});
        await expectLater(delete(), failsWith(AuthFailure.staffAccount));
        expect((await db.doc('users/me').get())['role'], role);
        expect(
          (await db.doc('reports/mine-1').get())['description'],
          'my text 1',
        );
        expect(server.accounts, contains(email));
      });
    }

    test('an account that is already gone is a finished deletion', () async {
      server.accounts.clear();
      server.errors['reload'] = FirebaseAuthException(code: 'user-not-found');
      expect(
        await repository.confirmIdentity(currentPassword: 'right-one'),
        IdentityCheck.alreadyDeleted,
      );
    });
  });

  group('the phone', () {
    Future<void> fill() async {
      await unsent.save(_report('me', '1'), DateTime(2027));
      await unsent.save(_report('other', '2'), DateTime(2027));
      await rememberEmail('someone@example.com');
      await const SeenStatusStore().save('me', {'i-1': IssueStatus.planned});
    }

    test('finish deletes everything of this account only', () async {
      await fill();
      await cleanup.begin('me');
      await cleanup.finish('me');
      expect(await unsent.load('me'), isEmpty);
      expect(await unsent.load('other'), hasLength(1));
      expect(await loadRememberedEmail(), isNull);
      expect(await const SeenStatusStore().load('me'), isNull);
      expect(cleared, 1);
      await cleanup.resume(null);
      expect(cleared, 1, reason: 'nothing is left to do');
    });

    test('closed in the middle: the next start does the rest', () async {
      await fill();
      await cleanup.begin('me');
      await cleanup.resume(null);
      expect(await unsent.load('me'), isEmpty);
      expect(cleared, 1);
    });

    test(
      'the account is still there: nothing is deleted, also later',
      () async {
        await fill();
        await cleanup.begin('me');
        await cleanup.resume('me');
        await cleanup.resume(null);
        expect(await unsent.load('me'), hasLength(1));
        expect(cleared, 0);
      },
    );

    test('somebody else is signed in: their waiting data stays', () async {
      await fill();
      await cleanup.begin('me');
      await cleanup.resume('other');
      expect(await unsent.load('me'), isEmpty);
      expect(await unsent.load('other'), hasLength(1));
      expect(await loadRememberedEmail(), isNotNull);
      expect(cleared, 0);
    });

    test('a step that fails does not stop the others', () async {
      await fill();
      var photos = 0;
      final broken = PhoneCleanup(
        unsent: UnsentReportStore(
          privateFolder: () async => throw PlatformException(code: 'x'),
        ),
        drive: DriveFileStore(privateFolder: () async => phone),
        clearDatabase: () async => throw StateError('busy'),
        deletePhotos: () async => photos++,
      );
      await broken.finish('me');
      expect(await loadRememberedEmail(), isNull);
      expect(photos, 1);
    });
  });

  testWidgets('the login screen is next, so nothing of the account is open', (
    tester,
  ) async {
    await open(tester);
    await openDelete(tester);
    await submit(tester, _password);
    await tapOn(tester, find.text(l10n.deleteAccountConfirm));
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
