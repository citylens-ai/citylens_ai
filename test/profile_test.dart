// S-12, the personal area (SF-7): details, name, change of password, the side
// menu, the languages, small phones, 130% text and Back.
//
// The texts are drawn with the fonts of a phone: the default test font is
// much wider, so with it the sizes measured here would mean nothing.

import 'dart:async';

import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/auth/auth_fields.dart';
import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/route_access.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/profile/account_card.dart';
import 'package:citylens_ai/features/profile/profile_name.dart';
import 'package:citylens_ai/features/profile/profile_screen.dart';
import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';
import 'package:citylens_ai/widgets/plain_header.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'back_button_test.dart' show AndroidBack;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _oldPassword = FakeAuthRepository.testPassword;
const _newPassword = 'another456';
const _resident = 'resident@test.com';

late FakeAuthRepository _auth;
late AppLocalizations _l10n;

final Finder _name = find.descendant(
  of: find.byType(AccountCard),
  matching: find.byType(TextFormField),
);
Finder _password(int i) => find.byType(PasswordField).at(i);
Finder _button(String label) => find.widgetWithText(FilledButton, label);

/// Starts the app, logs in as [email] and opens S-12 from the side menu.
Future<void> _open(
  WidgetTester tester, {
  String email = _resident,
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

  final issues = FakeIssueRepository();
  await tester.pumpWidget(
    CityLensApp(
      authRepository: _auth,
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
    ),
  );
  await tester.pumpAndSettle();
  await logIn(tester, email, loginLabel: _l10n.login);
  await _openFromMenu(tester);
}

Future<void> _openMenu(WidgetTester tester) async {
  tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
  await tester.pumpAndSettle();
}

Future<void> _openFromMenu(WidgetTester tester) async {
  await _openMenu(tester);
  await tester.tap(find.text(_l10n.profileTitle));
  await tester.pumpAndSettle();
  expect(find.byType(ProfileScreen), findsOneWidget);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Future<void> _saveName(WidgetTester tester, String name) async {
  await tester.enterText(_name, name);
  await _tap(tester, _button(_l10n.saveName));
  await tester.pump();
}

Future<void> _changePassword(
  WidgetTester tester, {
  String current = _oldPassword,
  String next = _newPassword,
  String? repeat,
}) async {
  await tester.enterText(_password(0), current);
  await tester.enterText(_password(1), next);
  await tester.enterText(_password(2), repeat ?? next);
  await _tap(tester, _button(_l10n.changePasswordButton));
  await tester.pumpAndSettle();
}

String _textOf(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .controller
    .text;

bool _isHidden(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .obscureText;

/// True when the button can be pressed (it has its text and no spinner).
bool _isFree(WidgetTester tester, String label) =>
    _button(label).evaluate().isNotEmpty &&
    tester.widget<FilledButton>(_button(label)).onPressed != null;

void main() {
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _auth = FakeAuthRepository();
    appAppearance.value = ThemeMode.light;
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
  });

  group('the rules of a name', () {
    test('spaces, line breaks and invisible characters', () {
      expect(normalizeName('  Dana \n\t Levi  '), 'Dana Levi');
      expect(normalizeName('\u202EDana\u200B'), 'Dana');
      expect(normalizeName(' \n '), isEmpty);
      expect(normalizeName('\u200B\uFEFF'), isEmpty);
    });

    test('60 characters are allowed, 61 are not', () {
      expect(isNameTooLong('a' * 60), isFalse);
      expect(isNameTooLong('  ${'a' * 60}  '), isFalse);
      expect(isNameTooLong('a' * 61), isTrue);
    });

    test('a joined emoji counts at least like in the security rules', () {
      const family = '👨‍👩‍👧‍👦'; // one character on the screen
      expect(isNameTooLong(family * 6), isTrue);
      expect((family * 5).runes.length, lessThanOrEqualTo(maxNameLength));
      expect(normalizeName(family), family);
    });
  });

  test('every signed-in role may open the screen, nobody else', () {
    for (final role in UserRole.values) {
      expect(canOpenRoute(AppRoutes.profile, role), isTrue);
    }
    expect(canOpenRoute(AppRoutes.profile, null), isFalse);
  });

  group('details', () {
    for (final role in UserRole.values) {
      testWidgets('${role.name}: email and role, read only', (tester) async {
        await _open(tester, email: '${role.name}@test.com');
        final card = find.byType(AccountCard);
        for (final text in ['${role.name}@test.com', role.label(_l10n)]) {
          expect(
            find.descendant(of: card, matching: find.text(text)),
            findsOneWidget,
          );
        }
        // The name is the only field of the card.
        expect(_name, findsOneWidget);
        expect(_textOf(tester, _name), isEmpty);
      });
    }

    for (final (language, onTheRight) in [
      ('he', true),
      ('ar', true),
      ('en', false),
    ]) {
      testWidgets('$language: a long email starts on the side of the screen', (
        tester,
      ) async {
        const long = 'a.very.long.name.for.a.small.phone@some.long.example.com';
        // The fake waits for a real moment between account and document.
        await tester.runAsync(() async {
          await _auth.signUp(
            email: long,
            password: _oldPassword,
            language: language,
          );
          await _auth.signOut();
        });
        await _open(
          tester,
          email: long,
          language: language,
          size: const Size(320, 640),
          textScale: 1.3,
        );
        final email = find.descendant(
          of: find.byType(AccountCard),
          matching: find.text(long),
        );
        final text = tester.renderObject<RenderParagraph>(
          find.descendant(of: email, matching: find.byType(RichText)),
        );
        final lines = text.getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: long.length),
        );
        expect(lines.length, greaterThan(1));
        for (final line in lines) {
          onTheRight
              ? expect(
                  line.right,
                  moreOrLessEquals(text.size.width, epsilon: 1),
                )
              : expect(line.left, moreOrLessEquals(0, epsilon: 1));
        }
      });
    }

    testWidgets('a role change in the console closes the screen', (
      tester,
    ) async {
      await _open(tester);
      _auth.changeRole(_resident, UserRole.crew);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('name', () {
    testWidgets('saved without extra spaces, and shown in the side menu', (
      tester,
    ) async {
      await _open(tester);
      await _saveName(tester, '  Dana   Levi ');
      await tester.pumpAndSettle();
      expect(find.text(_l10n.nameSaved), findsOneWidget);
      expect(_auth.nameOf(_resident), 'Dana Levi');
      expect(_textOf(tester, _name), 'Dana Levi');
      // Saving does not leave the screen.
      expect(find.byType(ProfileScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _openMenu(tester);
      expect(
        find.descendant(
          of: find.byType(AppDrawer),
          matching: find.text('Dana Levi'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('an empty field removes it', (tester) async {
      _auth.setNameOf(_resident, 'Dana');
      await _open(tester);
      expect(_textOf(tester, _name), 'Dana');
      await _saveName(tester, '   ');
      await tester.pumpAndSettle();
      expect(find.text(_l10n.nameRemoved), findsOneWidget);
      expect(_auth.nameOf(_resident), isNull);
    });

    testWidgets('too long: a message, and nothing is sent', (tester) async {
      await _open(tester);
      await _saveName(tester, 'a' * 61);
      await tester.pumpAndSettle();
      expect(find.text(_l10n.nameTooLong(maxNameLength)), findsOneWidget);
      expect(_auth.nameSaves, 0);
    });

    testWidgets('a failure is shown and the text stays', (tester) async {
      await _open(tester);
      _auth.failNextWith = AuthFailure.unknown;
      await _saveName(tester, 'Dana');
      await tester.pumpAndSettle();
      expect(find.text(_l10n.authErrorUnknown), findsOneWidget);
      expect(_textOf(tester, _name), 'Dana');
      expect(_isFree(tester, _l10n.saveName), isTrue);
    });

    testWidgets('two quick taps save once', (tester) async {
      await _open(tester);
      _auth.nameAnswer = Completer();
      await tester.enterText(_name, 'Dana');
      final button = _button(_l10n.saveName);
      await _tap(tester, button);
      await tester.tap(button);
      await tester.pump();
      expect(_auth.nameSaves, 1);
      _auth.nameAnswer!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('no connection: after 10 seconds a message and a free button', (
      tester,
    ) async {
      await _open(tester);
      _auth.nameAnswer = Completer();
      await _saveName(tester, 'Dana');
      await tester.pump(const Duration(seconds: 9));
      expect(_isFree(tester, _l10n.saveName), isFalse);
      expect(find.text(_l10n.namePending), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(_l10n.namePending), findsOneWidget);
      expect(_isFree(tester, _l10n.saveName), isTrue);

      // The connection is back: saved, and no error.
      _auth.nameAnswer!.complete();
      await tester.pumpAndSettle();
      expect(_auth.nameOf(_resident), 'Dana');
      expect(find.byType(AuthErrorBanner), findsNothing);
    });

    testWidgets('a late refusal is shown while the screen is open', (
      tester,
    ) async {
      await _open(tester);
      _auth.nameAnswer = Completer();
      await _saveName(tester, 'Dana');
      await tester.pump(AccountCard.answerTimeout);
      _auth.nameAnswer!.completeError(const AuthException(AuthFailure.unknown));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.authErrorUnknown), findsOneWidget);
    });

    testWidgets('a late refusal of an old save is ignored after a new one', (
      tester,
    ) async {
      await _open(tester);
      final old = _auth.nameAnswer = Completer();
      await _saveName(tester, 'Dana');
      await tester.pump(AccountCard.answerTimeout);
      await tester.pump();
      _auth.nameAnswer = null;
      await _saveName(tester, 'Noa');
      old.completeError(const AuthException(AuthFailure.unknown));
      await tester.pumpAndSettle();
      expect(find.byType(AuthErrorBanner), findsNothing);
      expect(_auth.nameOf(_resident), 'Noa');
    });

    for (final afterTimeout in [false, true]) {
      testWidgets('screen closed ${afterTimeout ? 'after' : 'before'} the 10 '
          'seconds: a late refusal shows nothing', (tester) async {
        await _open(tester);
        _auth.nameAnswer = Completer();
        await _saveName(tester, 'Dana');
        if (afterTimeout) await tester.pump(AccountCard.answerTimeout);
        await tester.tap(find.byType(BackButton));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(ProfileScreen), findsNothing);

        _auth.nameAnswer!.completeError(
          const AuthException(AuthFailure.unknown),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AuthErrorBanner), findsNothing);
        expect(find.text(_l10n.authErrorUnknown), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a change on another device reaches the field, but never '
        'replaces an edit', (tester) async {
      await _open(tester);
      _auth.setNameOf(_resident, 'Dana');
      await tester.pumpAndSettle();
      expect(_textOf(tester, _name), 'Dana');
      await tester.enterText(_name, 'Dana L');
      _auth.setNameOf(_resident, 'Noa');
      await tester.pumpAndSettle();
      expect(_textOf(tester, _name), 'Dana L');
    });
  });

  group('change password', () {
    testWidgets('success: still signed in, fields empty and hidden', (
      tester,
    ) async {
      await _open(tester);
      // Shown before the change; the new empty field is hidden again.
      await _tap(tester, find.byTooltip(_l10n.showPassword).first);
      await tester.pump();
      expect(_isHidden(tester, _password(0)), isFalse);

      await _changePassword(tester);
      expect(find.text(_l10n.passwordChanged), findsOneWidget);
      expect(_auth.isPassword(_resident, _newPassword), isTrue);
      expect(find.byType(ProfileScreen), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        expect(_textOf(tester, _password(i)), isEmpty);
        expect(_isHidden(tester, _password(i)), isTrue);
      }
    });

    testWidgets('then the old password is refused and the new one works', (
      tester,
    ) async {
      await _open(tester);
      await _changePassword(tester);
      await _auth.signOut();
      await tester.pumpAndSettle();
      await logIn(tester, _resident, loginLabel: _l10n.login);
      expect(find.text(_l10n.authErrorInvalidCredentials), findsOneWidget);
      await logIn(
        tester,
        _resident,
        password: _newPassword,
        loginLabel: _l10n.login,
      );
      await _openFromMenu(tester);
    });

    testWidgets('wrong current password: its own message', (tester) async {
      await _open(tester);
      await _changePassword(tester, current: 'not-the-one');
      expect(find.text(_l10n.authErrorWrongCurrentPassword), findsOneWidget);
      expect(find.text(_l10n.authErrorInvalidCredentials), findsNothing);
      expect(_auth.isPassword(_resident, _oldPassword), isTrue);
    });

    testWidgets('empty, short or different: under the field, nothing sent', (
      tester,
    ) async {
      await _open(tester);
      await _changePassword(tester, current: '');
      expect(find.text(_l10n.passwordRequired), findsOneWidget);
      await _changePassword(tester, next: '12345');
      expect(find.text(_l10n.passwordTooShort(6)), findsOneWidget);
      await _changePassword(tester, repeat: 'different1');
      expect(find.text(_l10n.passwordsDoNotMatch), findsOneWidget);
      expect(_auth.passwordChanges, 0);
    });

    for (final failure in [
      AuthFailure.weakPassword,
      AuthFailure.tooManyRequests,
      AuthFailure.network,
      AuthFailure.unknown,
    ]) {
      testWidgets('${failure.name}: a clear message, and a free button', (
        tester,
      ) async {
        await _open(tester);
        _auth.failNextWith = failure;
        await _changePassword(tester);
        expect(find.text(failure.message(_l10n)), findsOneWidget);
        expect(_isFree(tester, _l10n.changePasswordButton), isTrue);
        expect(_auth.isPassword(_resident, _oldPassword), isTrue);
      });
    }

    testWidgets('hidden by default, with a button to show each field', (
      tester,
    ) async {
      await _open(tester);
      for (var i = 0; i < 3; i++) {
        expect(_isHidden(tester, _password(i)), isTrue);
      }
      expect(find.byTooltip(_l10n.showPassword), findsNWidgets(3));
      await _tap(tester, find.byTooltip(_l10n.showPassword).at(1));
      await tester.pump();
      expect(_isHidden(tester, _password(0)), isTrue);
      expect(_isHidden(tester, _password(1)), isFalse);
      await _tap(tester, find.byTooltip(_l10n.hidePassword));
      await tester.pump();
      expect(_isHidden(tester, _password(1)), isTrue);
    });

    testWidgets('leaving the screen clears the fields', (tester) async {
      await _open(tester);
      await tester.enterText(_password(0), _oldPassword);
      final controller = tester.widget<PasswordField>(_password(0)).controller;
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
      await _openFromMenu(tester);
      for (var i = 0; i < 3; i++) {
        expect(_textOf(tester, _password(i)), isEmpty);
      }
    });

    testWidgets('no password in the log, on success and on failure', (
      tester,
    ) async {
      final log = <String?>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => log.add(message);
      try {
        await _open(tester);
        await _changePassword(tester, current: 'not-the-one');
        await _changePassword(tester);
      } finally {
        debugPrint = original;
      }
      for (final secret in ['not-the-one', _oldPassword, _newPassword]) {
        expect(log.join('\n').contains(secret), isFalse);
      }
      expect(
        const AuthException(AuthFailure.wrongCurrentPassword).toString(),
        'AuthException(wrongCurrentPassword)',
      );
    });
  });

  group('layout', () {
    for (final language in ['he', 'ar', 'en']) {
      for (final size in const [Size(320, 568), Size(360, 640)]) {
        testWidgets('$language, $size, text 130%: nothing is cut', (
          tester,
        ) async {
          _auth.setNameOf(_resident, 'W' * maxNameLength);
          await _open(tester, language: language, size: size, textScale: 1.3);
          // A layout that is too small reports an exception.
          await _saveName(tester, 'a' * 61);
          await _changePassword(tester, current: '', next: '1', repeat: '2');
          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(tester.element(find.byType(AccountCard))),
            language == 'en' ? TextDirection.ltr : TextDirection.rtl,
          );
          expect(
            find.descendant(
              of: find.byType(PlainHeader),
              matching: find.text(_l10n.profileTitle),
            ),
            findsOneWidget,
          );

          // The longest name, in the side menu.
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await _openMenu(tester);
          expect(find.text('W' * maxNameLength), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('keyboard open: the field in use and its error are visible', (
      tester,
    ) async {
      await _open(tester, size: const Size(360, 640), textScale: 1.3);
      const keyboard = 270.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
      await tester.pumpAndSettle();
      await tester.enterText(_password(0), _oldPassword);
      await _tap(tester, _password(1));
      await tester.enterText(_password(1), '123');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final rect = tester.getRect(_password(1));
      expect(find.text(_l10n.passwordTooShort(6)), findsOneWidget);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(640 - keyboard + 0.01));
    });

    testWidgets('touch targets are at least 48x48', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.ensureVisible(_button(_l10n.changePasswordButton));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  testWidgets('Back closes only the language menu, and then goes home', (
    tester,
  ) async {
    final back = AndroidBack(tester);
    await _open(tester);
    await tester.tap(find.byType(LanguageMenuButton));
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNWidgets(3));

    await back.press();
    expect(find.byType(MenuItemButton), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);

    await back.press();
    expect(find.byType(ProfileScreen), findsNothing);
    expect(back.appClosed, isFalse);
  });

  testWidgets('"Next" on the keyboard goes to the next password field', (
    tester,
  ) async {
    await _open(tester);
    bool hasFocus(int i) => tester
        .widget<EditableText>(
          find.descendant(
            of: _password(i),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;
    await _tap(tester, _password(0));
    await tester.pumpAndSettle();
    for (var i = 1; i < 3; i++) {
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(hasFocus(i), isTrue, reason: 'field $i');
    }
  });

  testWidgets('changing the language keeps what was typed', (tester) async {
    await _open(tester);
    await tester.enterText(_name, 'Dana');
    setAppLanguage('en');
    await tester.pumpAndSettle();
    expect(find.text('Personal area'), findsOneWidget);
    expect(_textOf(tester, _name), 'Dana');
  });
}
