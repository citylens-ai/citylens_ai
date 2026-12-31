// S-0, the choice of a role (FR-70): when it is shown, what it changes on the
// login screen, Back, and the message after a sign-in to another role.

import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/role_look.dart';
import 'package:citylens_ai/features/auth/role_notice.dart';
import 'package:citylens_ai/features/auth/role_selection_screen.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/close_task/task_details_screen.dart';
import 'package:citylens_ai/features/daily_route/daily_route_screen.dart';
import 'package:citylens_ai/features/report/new_report_screen.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'back_button_test.dart' show AndroidBack;
import 'fake_auth_repository.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn, startApp, tapText;

final _he = lookupAppLocalizations(const Locale('he'));

/// The message, in any language and for any role.
final _notice = find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      UserRole.values.any(
        (role) => ['he', 'ar', 'en'].any(
          (code) =>
              lookupAppLocalizations(Locale(code)).signedInAs(role.name) ==
              widget.data,
        ),
      ),
);

Finder _card(String text) => find.descendant(
  of: find.byType(RoleSelectionScreen),
  matching: find.text(text),
);

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    chosenRole.value = null;
  });
  tearDown(() {
    setAppLanguage('he');
  });

  group('when it is shown', () {
    testWidgets('the first time; the choice opens S-1 and is saved', (
      tester,
    ) async {
      await startApp(tester);
      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(BackButton), findsNothing);

      await tapText(tester, _he.roleCrew);
      expect(find.byType(LoginScreen), findsOneWidget);

      // The next start of the app.
      chosenRole.value = null;
      await loadChosenRole();
      expect(chosenRole.value, UserRole.crew);
    });

    test('nothing saved, or an unknown value: no choice', () async {
      await loadChosenRole();
      expect(chosenRole.value, isNull);
      SharedPreferences.setMockInitialValues({'chosen_role': 'admin'});
      await loadChosenRole();
      expect(chosenRole.value, isNull);
    });

    testWidgets('a returning user goes straight to S-1', (tester) async {
      chosenRole.value = UserRole.manager;
      await startApp(tester);
      expect(find.byType(RoleSelectionScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('a signed-in user never sees it, and a logout opens S-1', (
      tester,
    ) async {
      chosenRole.value = UserRole.resident;
      final auth = await startApp(tester);
      await logIn(tester, 'resident@test.com');
      expect(find.byType(NewReportScreen), findsOneWidget);
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.byType(RoleSelectionScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('S-1 after the choice', () {
    for (final role in UserRole.values) {
      testWidgets('${role.name}: the pill, and sign-up only for residents', (
        tester,
      ) async {
        await startApp(tester);
        await tapText(tester, role.label(_he));
        expect(
          find.descendant(
            of: find.byType(RolePill),
            matching: find.text(role.label(_he)),
          ),
          findsOneWidget,
        );
        final isResident = role == UserRole.resident;
        expect(
          find.text(_he.createAccount),
          isResident ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(_he.staffAccountsNote),
          isResident ? findsNothing : findsOneWidget,
        );
      });
    }

    testWidgets('a wrong password says the same for every choice', (
      tester,
    ) async {
      for (final role in UserRole.values) {
        chosenRole.value = role;
        await startApp(tester);
        // The text depends only on the field that the choice shows (SF-20),
        // never on the account: also not on whether it exists.
        final wrong = role == UserRole.resident
            ? _he.authErrorInvalidCredentials
            : _he.staffLoginError;
        for (final email in [
          'crew@test.com',
          'manager@test.com',
          'resident@test.com',
          'nobody@test.com',
        ]) {
          await logIn(tester, email, password: 'wrong-pass');
          expect(find.text(wrong), findsOneWidget, reason: email);
          expect(find.byType(RolePill), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('Back', () {
    testWidgets('the arrow and the phone lead to S-0, which marks the last '
        'choice; there Back closes the app', (tester) async {
      chosenRole.value = UserRole.crew;
      final back = AndroidBack(tester);
      await startApp(tester);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
      expect(
        tester
            .widget<RoleSelectionScreen>(find.byType(RoleSelectionScreen))
            .last,
        UserRole.crew,
      );
      // Going back is not a new choice.
      expect(chosenRole.value, UserRole.crew);

      await tapText(tester, _he.roleManager);
      expect(find.byType(LoginScreen), findsOneWidget);
      await back.press();
      expect(back.appClosed, isFalse);
      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      await back.press();
      expect(back.appClosed, isTrue);
    });

    testWidgets('an open language menu takes the first Back', (tester) async {
      chosenRole.value = UserRole.crew;
      final back = AndroidBack(tester);
      await startApp(tester);
      await tester.tap(find.byType(LanguageMenuButton));
      await tester.pumpAndSettle();
      await back.press();
      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      await back.press();
      expect(find.byType(RoleSelectionScreen), findsOneWidget);
    });
  });

  group('message after the sign-in', () {
    Future<void> signIn(
      WidgetTester tester,
      UserRole picked,
      UserRole account,
    ) async {
      chosenRole.value = picked;
      await startApp(tester);
      await logIn(tester, '${account.name}@test.com');
    }

    testWidgets('another role: once, over the right home screen', (
      tester,
    ) async {
      await signIn(tester, UserRole.resident, UserRole.crew);
      final text = _he.signedInAs('crew');
      expect(find.byType(DailyRouteScreen), findsOneWidget);
      expect(find.text(text), findsOneWidget);

      // It covers the end of the task list, and touches go through it.
      await tester.tapAt(tester.getCenter(find.text(text)));
      await tester.pumpAndSettle();
      expect(find.byType(TaskDetailsScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // It goes away by itself, and a rebuild does not bring it back.
      await tester.pump(RoleNotice.time);
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      setAppLanguage('en');
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
    });

    for (final role in UserRole.values) {
      testWidgets('${role.name}, same role: nothing', (tester) async {
        await signIn(tester, role, role);
        expect(_notice, findsNothing);
      });
    }

    testWidgets('a role change later is not a sign-in', (tester) async {
      chosenRole.value = UserRole.resident;
      final auth = await startApp(tester);
      await logIn(tester, 'resident@test.com');
      auth.changeRole('resident@test.com', UserRole.manager);
      await tester.pumpAndSettle();
      expect(_notice, findsNothing);
    });

    testWidgets('an app start while signed in shows nothing', (tester) async {
      chosenRole.value = UserRole.resident;
      final auth = FakeAuthRepository();
      await auth.signIn(
        email: 'crew@test.com',
        password: FakeAuthRepository.testPassword,
        language: 'he',
      );
      await startApp(tester, auth: auth);
      expect(find.byType(DailyRouteScreen), findsOneWidget);
      expect(_notice, findsNothing);
    });

    testWidgets('a failed sign-in shows nothing', (tester) async {
      chosenRole.value = UserRole.resident;
      final auth = await startApp(tester);
      auth.failNextWith = AuthFailure.network;
      await logIn(tester, 'crew@test.com');
      expect(_notice, findsNothing);
    });
  });

  group('layout', () {
    for (final language in ['he', 'ar', 'en']) {
      testWidgets('$language: 360x640 shows all three cards; 320x568 at 130% '
          'overflows nowhere', (tester) async {
        setAppLanguage(language);
        final l10n = lookupAppLocalizations(Locale(language));
        await startApp(tester);
        tester.view.physicalSize = const Size(360, 640) * 3;
        await tester.pumpAndSettle();
        expect(
          tester.getRect(_card(l10n.roleManagerAbout)).bottom,
          lessThan(640 - 48),
        );
        tester.view.physicalSize = const Size(320, 568) * 3;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
