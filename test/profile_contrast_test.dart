// NFR-10 on S-12 (SF-7), in light and in dark mode. Not in profile_test.dart:
// that file loads the fonts of a phone, and the thin edges of their letters
// make the measured contrast lower than the real one.

import 'package:citylens_ai/features/auth/auth_fields.dart';
import 'package:citylens_ai/features/google_sign_in/google_button.dart';
import 'package:citylens_ai/features/profile/account_card.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable, startApp;
import 'fake_auth_repository.dart';
import 'widget_test.dart' show logIn;

final _l10n = AppLocalizationsHe();

Future<void> _openMenu(WidgetTester tester) async {
  tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('${mode.name}: every text of S-12 is readable', (tester) async {
      await startApp(tester, mode);
      await logIn(tester, 'resident@test.com');
      await _openMenu(tester);
      await tester.tap(find.text(_l10n.profileTitle));
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-12');

      final name = find.descendant(
        of: find.byType(AccountCard),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(name, 'Dana Levi');
      await _press(tester, _l10n.saveName);
      await expectReadable(tester, 'S-12, name saved');

      for (var i = 0; i < 3; i++) {
        await tester.enterText(find.byType(PasswordField).at(i), 'wrong-one');
      }
      await _press(tester, _l10n.changePasswordButton);
      expect(find.text(_l10n.authErrorWrongCurrentPassword), findsOneWidget);
      await expectReadable(tester, 'S-12, wrong password');

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _openMenu(tester);
      expect(find.text('Dana Levi'), findsOneWidget);
      await expectReadable(tester, 'side menu with a name');
    });

    testWidgets('${mode.name}: Google on S-1 and S-12 is readable', (
      tester,
    ) async {
      final auth = FakeAuthRepository(googleAvailable: true);
      await startApp(tester, mode, auth: auth);
      Future<void> google() async {
        await tester.ensureVisible(find.byType(GoogleButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(GoogleButton));
        await tester.pumpAndSettle();
      }

      await google();
      await expectReadable(tester, 'S-1, Google choice closed');
      auth.googleEmail = 'new@gmail.com';
      await google();
      await _openMenu(tester);
      await tester.tap(find.text(_l10n.profileTitle));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(GoogleButton));
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-12, only Google');
      for (var i = 0; i < 2; i++) {
        await tester.enterText(find.byType(PasswordField).at(i), 'abc123');
      }
      await google();
      await tester.ensureVisible(find.text(_l10n.googleConnected));
      await tester.pumpAndSettle();
      await expectReadable(tester, 'S-12, password and Google');
    });
  }
}
