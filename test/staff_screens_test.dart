// The screens of the staff accounts: S-1 with a code, the first password, S-12
// of a worker (SF-20), and the workers of the manager, S-13 and S-14 (SF-21).

import 'dart:async';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/profile/change_email_card.dart';
import 'package:citylens_ai/features/profile/email_verification_card.dart';
import 'package:citylens_ai/features/staff/first_password_screen.dart';
import 'package:citylens_ai/features/staff/new_worker_card.dart';
import 'package:citylens_ai/features/staff/removed_account_screen.dart';
import 'package:citylens_ai/features/staff/staff_card.dart';
import 'package:citylens_ai/features/staff/staff_code.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:citylens_ai/features/staff/staff_screen.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/features/daily_route/daily_route_screen.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/fake_staff_repository.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _code = 'ABCD2345';
const _worker = 'worker@test.com';
const _password = FakeAuthRepository.testPassword;

late FakeAuthRepository _auth;
late FakeStaffRepository _staff;
late AppLocalizations _l10n;

Future<void> _start(
  WidgetTester tester, {
  UserRole role = UserRole.crew,
  String language = 'he',
  Size size = const Size(360, 780),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(language);
  _l10n = lookupAppLocalizations(Locale(language));
  chosenRole.value = role;
  final issues = FakeIssueRepository();
  await tester.pumpWidget(
    CityLensApp(
      authRepository: _auth,
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
      staffRepository: _staff,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _logIn(WidgetTester tester, String login) =>
    logIn(tester, login, loginLabel: _l10n.login);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text));

Future<void> _open(WidgetTester tester, String title) async {
  tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
  await tester.pumpAndSettle();
  await _tap(
    tester,
    find.descendant(of: find.byType(AppDrawer), matching: find.text(title)),
  );
}

Future<void> _openStaff(WidgetTester tester) async {
  await _logIn(tester, 'manager@test.com');
  await _open(tester, _l10n.staffTitle);
  expect(find.byType(StaffScreen), findsOneWidget);
}

/// Fills S-14 and presses the button.
Future<void> _add(
  WidgetTester tester, {
  String name = 'Dana Levi',
  String email = '',
  String? repeat,
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), name);
  await tester.enterText(find.byType(TextFormField).at(1), email);
  await tester.pumpAndSettle();
  if (email.isNotEmpty) {
    await tester.enterText(find.byType(TextFormField).at(2), repeat ?? email);
  }
  await _tap(tester, find.byType(FilledButton));
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _auth = FakeAuthRepository()..addWorker(_worker, code: _code, name: 'Dana');
    _staff = FakeStaffRepository([
      StaffMember(
        uid: 'a',
        name: 'Adam',
        code: _code,
        addedAt: DateTime(2026, 12, 20),
      ),
      const StaffMember(uid: 'old', email: 'old@mail.com'),
    ]);
  });
  tearDown(() {
    setAppLanguage('he');
    appAppearance.value = ThemeMode.system;
  });

  group('S-1 with a code', () {
    testWidgets('small letters and no dash; the first password is asked '
        'about once', (tester) async {
      await _start(tester);
      await _logIn(tester, 'abcd2345');
      expect(find.byType(FirstPasswordScreen), findsOneWidget);
      await _tapText(tester, _l10n.firstPasswordKeep);
      expect(find.byType(DailyRouteScreen), findsOneWidget);

      await _auth.signOut();
      await tester.pumpAndSettle();
      await _logIn(tester, 'ABCD-2345');
      expect(find.byType(DailyRouteScreen), findsOneWidget);
    });

    testWidgets('closing the app without an answer: asked again', (
      tester,
    ) async {
      await _start(tester);
      await _logIn(tester, _code);
      expect(find.byType(FirstPasswordScreen), findsOneWidget);
      await _auth.signOut();
      await tester.pumpAndSettle();
      await _logIn(tester, _worker);
      expect(find.byType(FirstPasswordScreen), findsOneWidget);
    });

    testWidgets('"change now" uses the card of S-12, and then the home '
        'screen opens', (tester) async {
      await _start(tester);
      await _logIn(tester, _code);
      await _tapText(tester, _l10n.firstPasswordChange);
      for (final (i, text) in [_password, 'another456', 'another456'].indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), text);
      }
      await _tapText(tester, _l10n.changePasswordButton);
      expect(find.byType(DailyRouteScreen), findsOneWidget);
      expect(_auth.isPassword(_worker, 'another456'), isTrue);
    });

    testWidgets('a wrong code and a wrong password look the same', (
      tester,
    ) async {
      await _start(tester);
      await _logIn(tester, 'ZZZZ-9999');
      expect(find.text(_l10n.staffLoginError), findsOneWidget);
      await logIn(tester, _code, password: 'wrong');
      expect(find.text(_l10n.staffLoginError), findsOneWidget);
      await _logIn(tester, 'ABCD-1');
      expect(find.text(_l10n.staffLoginInvalid), findsOneWidget);
    });

    testWidgets('old accounts still use the email; a resident has only '
        'the email field', (tester) async {
      await _start(tester);
      await _logIn(tester, 'crew@test.com');
      expect(find.byType(DailyRouteScreen), findsOneWidget);
      await _auth.signOut();
      chosenRole.value = UserRole.resident;
      await tester.pumpAndSettle();
      expect(find.text(_l10n.emailLabel), findsOneWidget);
      await _logIn(tester, _code);
      expect(find.text(_l10n.emailInvalid), findsOneWidget);
    });

    testWidgets('"remember me" keeps the code, but not for a resident', (
      tester,
    ) async {
      await _start(tester);
      await _tapText(tester, _l10n.rememberMe);
      await _logIn(tester, _code);
      await _auth.signOut();
      await tester.pumpAndSettle();
      expect(find.text('ABCD-2345'), findsWidgets);
      await tester.binding.handlePopRoute(); // S-0
      await tester.pumpAndSettle();
      await _tapText(tester, _l10n.roleResident);
      expect(find.text('ABCD-2345'), findsNothing);
    });

    testWidgets('forgot password: a refused lookup is not "sent"', (
      tester,
    ) async {
      await _start(tester);
      await _tapText(tester, _l10n.forgotPassword);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        _code,
      );
      _auth.failNextWith = AuthFailure.unknown;
      await _tapText(tester, _l10n.sendResetLink);
      expect(find.text(_l10n.authErrorUnknown), findsOneWidget);
      expect(find.text(_l10n.staffResetSent), findsNothing);
    });

    testWidgets('forgot password: always the same answer', (tester) async {
      await _start(tester);
      Future<void> ask(String login) async {
        await _tapText(tester, _l10n.forgotPassword);
        final dialog = find.byType(AlertDialog);
        await tester.enterText(
          find.descendant(of: dialog, matching: find.byType(TextFormField)),
          login,
        );
        await _tapText(tester, _l10n.sendResetLink);
      }

      await ask('abcd 2345');
      expect(_auth.codeResets, [_code]);
      expect(find.text(_l10n.staffResetSent), findsOneWidget);
      _auth.failNextWith = AuthFailure.tooManyRequests;
      await ask('ZZZZ9999');
      expect(find.text(_l10n.staffResetSent), findsOneWidget);
      await ask(_worker);
      expect(_auth.resetRequests, [_worker]);
      _auth.failNextWith = AuthFailure.network;
      await ask(_code);
      expect(find.text(_l10n.authErrorNetwork), findsOneWidget);
      expect(find.textContaining('@test.com'), findsNothing);
    });
  });

  group('S-12 of a worker', () {
    Future<void> openProfile(WidgetTester tester, String login) async {
      await _logIn(tester, login);
      if (find.byType(FirstPasswordScreen).evaluate().isNotEmpty) {
        await _tapText(tester, _l10n.firstPasswordKeep);
      }
      await _open(tester, _l10n.profileTitle);
    }

    testWidgets('the code, the email, and a new email', (tester) async {
      await _start(tester);
      await openProfile(tester, _code);
      expect(find.text('ABCD-2345'), findsOneWidget);
      expect(find.text(_worker), findsOneWidget);
      expect(find.byType(EmailVerificationCard), findsOneWidget);

      final fields = find.descendant(
        of: find.byType(ChangeEmailCard),
        matching: find.byType(TextFormField),
      );
      Future<void> change(String email, String password) async {
        await tester.enterText(fields.at(0), email);
        await tester.enterText(fields.at(1), password);
        await _tapText(tester, _l10n.changeEmailButton);
      }

      await change(_worker, _password);
      expect(find.text(_l10n.sameEmail), findsOneWidget);
      await change('new@mail.com', 'wrong');
      expect(find.text(_l10n.authErrorWrongCurrentPassword), findsOneWidget);
      expect(_auth.waitingEmails, isEmpty);
      await change('new@mail.com', _password);
      expect(_auth.waitingEmails, {_worker: 'new@mail.com'});
      expect(
        find.text(_l10n.changeEmailWaiting('\u2068new@mail.com\u2069')),
        findsOneWidget,
      );
      expect(find.text(_worker), findsOneWidget, reason: 'not changed yet');
    });

    testWidgets('a hidden address is never shown', (tester) async {
      final hidden = newHiddenEmail(hiddenEmailDomains.first);
      _auth.addWorker(hidden, code: 'WXYZ6789');
      await _start(tester);
      await openProfile(tester, 'WXYZ6789');
      expect(find.text(_l10n.noEmailYet), findsOneWidget);
      expect(find.text(_l10n.addEmailTitle), findsOneWidget);
      expect(find.byType(EmailVerificationCard), findsNothing);
      expect(find.textContaining('.invalid'), findsNothing);
    });

    testWidgets('an account from before: nothing new', (tester) async {
      await _start(tester);
      await openProfile(tester, 'crew@test.com');
      expect(find.byType(ChangeEmailCard), findsNothing);
      expect(find.text(_l10n.staffCodeLabel), findsNothing);
    });
  });

  group('a removed worker', () {
    testWidgets('leaves an open screen at once, and comes back when '
        'restored', (tester) async {
      await _start(tester);
      await _logIn(tester, 'crew@test.com');
      await _open(tester, _l10n.profileTitle);
      _auth.setRemoved('crew@test.com', true);
      await tester.pumpAndSettle();
      expect(find.byType(RemovedAccountScreen), findsOneWidget);
      expect(find.byType(DailyRouteScreen), findsNothing);

      // Not by a name of a route either.
      final context = tester.element(find.byType(RemovedAccountScreen));
      unawaited(Navigator.pushNamed(context, AppRoutes.dailyRoute));
      await tester.pumpAndSettle();
      expect(find.byType(DailyRouteScreen), findsNothing);

      _auth.setRemoved('crew@test.com', false);
      await tester.pumpAndSettle();
      expect(find.byType(DailyRouteScreen), findsOneWidget);
    });

    testWidgets('signing in shows only the message', (tester) async {
      _auth.setRemoved(_worker, true);
      await _start(tester);
      await _logIn(tester, _code);
      expect(find.text(_l10n.removedAccountTitle), findsOneWidget);
      await _tapText(tester, _l10n.logout);
      expect(find.text(_l10n.staffLoginLabel), findsOneWidget);
    });
  });

  group('S-13, the list', () {
    testWidgets('only a manager has it', (tester) async {
      await _start(tester);
      await _logIn(tester, 'crew@test.com');
      final context = tester.element(find.byType(DailyRouteScreen));
      unawaited(Navigator.pushNamed(context, AppRoutes.staff));
      await tester.pumpAndSettle();
      expect(find.byType(StaffScreen), findsNothing);
    });

    testWidgets('name or email, code, date; removing waits for the '
        'server', (tester) async {
      await _start(tester, role: UserRole.manager);
      await _openStaff(tester);
      expect(find.textContaining('Adam'), findsOneWidget);
      expect(find.textContaining('ABCD-2345'), findsOneWidget);
      expect(find.textContaining('2026'), findsOneWidget);
      expect(find.textContaining('old@mail.com'), findsOneWidget);

      final card = find.byType(StaffCard).first;
      Finder inCard(String text) =>
          find.descendant(of: card, matching: find.text(text));
      await _tap(tester, inCard(_l10n.staffRemove));
      await _tapText(tester, _l10n.cancel);
      expect(inCard(_l10n.staffActive), findsOneWidget);

      _staff.hold = Completer();
      await _tap(tester, inCard(_l10n.staffRemove));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_l10n.staffRemove),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(inCard(_l10n.staffWaiting), findsOneWidget);
      expect(inCard(_l10n.staffActive), findsOneWidget);
      _staff
        ..failNext = StaffFailure.network
        ..hold!.complete()
        ..hold = null;
      await tester.pumpAndSettle();
      expect(inCard(_l10n.staffErrorNetwork), findsOneWidget);
      expect(inCard(_l10n.staffActive), findsOneWidget);

      await _tap(tester, inCard(_l10n.staffRemove));
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(_l10n.staffRemove),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_l10n.staffRemoved), findsOneWidget);
      expect(find.text(_l10n.staffRestore), findsOneWidget);
    });

    testWidgets('restoring needs no question', (tester) async {
      _staff = FakeStaffRepository([
        const StaffMember(uid: 'a', name: 'Adam', active: false),
      ]);
      await _start(tester, role: UserRole.manager);
      await _openStaff(tester);
      expect(find.text(_l10n.staffRemoved), findsOneWidget);
      await _tapText(tester, _l10n.staffRestore);
      expect(find.text(_l10n.staffActive), findsOneWidget);
    });
  });

  group('S-14, a new worker', () {
    Future<void> openAdd(WidgetTester tester) async {
      await _start(tester, role: UserRole.manager);
      await _openStaff(tester);
      await _tapText(tester, _l10n.staffAdd);
    }

    testWidgets('without an email: a warning, then the code and the '
        'password, once', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      await openAdd(tester);
      expect(find.text(_l10n.staffNoEmailNote), findsOneWidget);
      await _add(tester);
      final worker = _staff.added.single;
      expect((worker.name, worker.email), ('Dana Levi', null));
      expect(find.text(formatStaffCode(worker.code)), findsOneWidget);
      expect(find.text(worker.password), findsOneWidget);
      expect(find.text(_l10n.staffPasswordOnce), findsOneWidget);
      await _tapText(tester, _l10n.copy);
      expect(copied.single, contains(worker.password));
      expect(copied.single, contains(formatStaffCode(worker.code)));

      // Back asks first, because the password is gone after it.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(_l10n.staffCloseTitle), findsOneWidget);
      await _tapText(tester, _l10n.cancel);
      expect(find.byType(NewWorkerCard), findsOneWidget);
      await _tapText(tester, _l10n.done);
      await _tapText(tester, _l10n.staffCloseYes);
      expect(find.byType(StaffScreen), findsOneWidget);
      expect(find.textContaining('Dana Levi'), findsOneWidget);
      expect(find.text(worker.password), findsNothing);
      expect(_auth.roleOf('manager@test.com'), UserRole.manager);
    });

    testWidgets('no name, a wrong email, two different emails', (tester) async {
      await openAdd(tester);
      await _add(tester, name: ' ', email: 'dana', repeat: 'dina');
      expect(find.text(_l10n.staffNameRequired), findsOneWidget);
      expect(find.text(_l10n.emailInvalid), findsOneWidget);
      expect(find.text(_l10n.staffEmailsDiffer), findsOneWidget);
      await _add(tester, email: 'x@${hiddenEmailDomains.first}');
      expect(find.text(_l10n.emailInvalid), findsOneWidget);
      expect(_staff.added, isEmpty);
      await _add(tester, email: 'Dana@mail.com', repeat: 'dana@mail.com ');
      expect(_staff.added.single.email, 'dana@mail.com');
    });

    testWidgets('trying again continues the same worker; other details '
        'are another worker', (tester) async {
      await openAdd(tester);
      _staff.failNext = StaffFailure.unfinished;
      await _add(tester, email: 'a@mail.com');
      expect(find.text(_l10n.staffErrorUnfinished), findsOneWidget);
      _staff.failNext = StaffFailure.emailInUse;
      await _tapText(tester, _l10n.staffTryAgain);
      expect(find.text(_l10n.staffErrorEmailInUse), findsOneWidget);
      await _add(tester, email: 'b@mail.com');
      final [first, second, third] = _staff.added;
      expect(second, same(first));
      expect(third, isNot(same(first)));
      expect(third.password, isNot(first.password));
    });
  });

  group('small phones, large text, light and dark', () {
    for (final (language, mode) in [
      ('he', ThemeMode.light),
      ('ar', ThemeMode.dark),
      ('en', ThemeMode.dark),
      ('en', ThemeMode.light),
    ]) {
      testWidgets('$language ${mode.name}: manager', (tester) async {
        appAppearance.value = mode;
        await _start(
          tester,
          role: UserRole.manager,
          language: language,
          size: const Size(320, 568),
          textScale: 1.3,
        );
        await _openStaff(tester);
        await _check(tester);
        await _tapText(tester, _l10n.staffAdd);
        await _check(tester);
        await _add(tester, email: 'a@mail.com', repeat: 'b');
        await _check(tester);
        await _add(tester, email: 'a@mail.com');
        expect(find.byType(NewWorkerCard), findsOneWidget);
        await _check(tester);
      });

      testWidgets('$language ${mode.name}: worker', (tester) async {
        appAppearance.value = mode;
        await _start(
          tester,
          language: language,
          size: const Size(320, 568),
          textScale: 1.3,
        );
        await _check(tester);
        await _logIn(tester, _code);
        await _check(tester);
        await _tapText(tester, _l10n.firstPasswordKeep);
        await _open(tester, _l10n.profileTitle);
        await tester.ensureVisible(find.byType(ChangeEmailCard));
        await _check(tester);
        _auth.setRemoved(_worker, true);
        await tester.pumpAndSettle();
        await _check(tester);
      });
    }
  });
}

Future<void> _check(WidgetTester tester) async {
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}
