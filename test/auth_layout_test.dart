// The layout of S-1 and S-11 (SF-1, designed by simadokhan): small phones,
// 130% text, the open keyboard, touch targets and the logo of each mode.
//
// The texts are drawn with the fonts of a phone: the default test font is
// much wider, so with it the sizes measured here would mean nothing.

import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:citylens_ai/widgets/app_logo.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn, startApp;

const _languages = ['he', 'ar', 'en'];
const _statusBar = 24.0;

/// The three-button bar of Android, the tallest one.
const _navigationBar = 48.0;
const _keyboard = 270.0;

/// Starts the app, signed out, on a phone of [size] with system bars.
Future<AppLocalizations> open(
  WidgetTester tester, {
  Size size = const Size(360, 640),
  double textScale = 1,
  String language = 'he',
}) async {
  setAppLanguage(language);
  await startApp(tester, textScale: textScale);
  tester.view.physicalSize = size * 3;
  const bars = FakeViewPadding(top: _statusBar * 3, bottom: _navigationBar * 3);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  await tester.pumpAndSettle();
  return lookupAppLocalizations(Locale(language));
}

Future<void> openKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard * 3);
  tester.view.padding = const FakeViewPadding(top: _statusBar * 3);
  await tester.pumpAndSettle();
}

/// The part of the screen between the status bar and what is at the bottom.
void expectOnScreen(WidgetTester tester, Finder finder, String what) {
  final view = tester.view;
  final height = view.physicalSize.height / view.devicePixelRatio;
  final bottom = view.viewInsets.bottom > 0 ? _keyboard : _navigationBar;
  final rect = tester.getRect(finder);
  expect(rect.top, greaterThanOrEqualTo(_statusBar), reason: '$what: top');
  expect(
    rect.bottom,
    lessThanOrEqualTo(height - bottom + 0.01),
    reason: '$what: bottom',
  );
}

Future<void> openSignUp(WidgetTester tester, AppLocalizations l10n) async {
  await tester.ensureVisible(find.text(l10n.createAccount));
  await tester.pumpAndSettle();
  await tester.tap(find.text(l10n.createAccount));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.light;
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
  });

  for (final language in _languages) {
    group(language, () {
      testWidgets('360x640: S-1 needs no scrolling to log in', (tester) async {
        final l10n = await open(tester, language: language);
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(scrollable.position.pixels, 0);
        expectOnScreen(tester, find.byType(AppLogo), 'logo');
        expectOnScreen(tester, find.byType(TextFormField).at(0), 'email');
        expectOnScreen(tester, find.byType(TextFormField).at(1), 'password');
        expectOnScreen(
          tester,
          find.widgetWithText(FilledButton, l10n.login),
          'login button',
        );
      });

      for (final scale in [1.0, 1.3]) {
        testWidgets('keyboard open, text x$scale: the focused field and its '
            'error stay visible', (tester) async {
          Future<void> check(int count, String button, String screen) async {
            for (var i = 0; i < count; i++) {
              tester.view.viewInsets = FakeViewPadding.zero;
              final field = find.byType(TextFormField).at(i);
              await tester.ensureVisible(field);
              await tester.pumpAndSettle();
              await tester.tap(field);
              await tester.pumpAndSettle();
              await openKeyboard(tester);
              expectOnScreen(tester, field, '$screen, field $i');

              // Sent with the field empty: the error appears under it.
              final submit = find.widgetWithText(FilledButton, button);
              await tester.ensureVisible(submit);
              await tester.pumpAndSettle();
              await tester.tap(submit);
              await tester.pumpAndSettle();
              final error = tester
                  .state<FormFieldState<String>>(field)
                  .errorText;
              // An empty "confirm password" equals the empty password.
              final shown = error == null
                  ? find.byType(TextFormField).at(0)
                  : field;
              // The field's box includes its error text.
              expectOnScreen(tester, shown, '$screen, error of field $i');
            }
          }

          final l10n = await open(tester, textScale: scale, language: language);
          await check(2, l10n.login, 'S-1');
          tester.view.viewInsets = FakeViewPadding.zero;
          await tester.pumpAndSettle();
          await openSignUp(tester, l10n);
          await check(3, l10n.signUpButton, 'S-11');
        });
      }

      testWidgets('320x568 at 130%: nothing overflows, targets are 48 px', (
        tester,
      ) async {
        final l10n = await open(
          tester,
          size: const Size(320, 568),
          textScale: 1.3,
          language: language,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await openSignUp(tester, l10n);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      });
    });
  }

  testWidgets('a tall phone uses the sizes of the design', (tester) async {
    await open(tester, size: const Size(411, 891));
    expect(tester.getSize(find.byType(AppLogo)), const Size.square(65));
  });

  testWidgets('the form is at most 440 px wide on a tablet', (tester) async {
    await open(tester, size: const Size(900, 1200));
    expect(
      tester.getSize(find.byType(TextFormField).first).width,
      lessThan(440),
    );
  });

  testWidgets('each mode has its own logo and status-bar icons', (
    tester,
  ) async {
    String asset([Finder? parent]) {
      final logo = parent == null
          ? find.byType(AppLogo)
          : find.descendant(of: parent, matching: find.byType(AppLogo));
      final image = tester.widget<Image>(
        find.descendant(of: logo, matching: find.byType(Image)),
      );
      return ((image.image as ResizeImage).imageProvider as AssetImage)
          .assetName;
    }

    Brightness? statusBarIcons() => tester
        .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .last
        .value
        .statusBarIconBrightness;

    await open(tester);
    expect(asset(), AppLogo.onLightAsset);
    expect(statusBarIcons(), Brightness.dark);

    appAppearance.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(asset(), AppLogo.onDarkAsset);
    expect(statusBarIcons(), Brightness.light);

    // The header of the side menu is dark in light mode too.
    appAppearance.value = ThemeMode.light;
    await tester.pumpAndSettle();
    await logIn(tester, 'resident@test.com');
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(asset(find.byType(AppDrawer)), AppLogo.onDarkAsset);
  });

  testWidgets('S-1 has no back button; S-11 has two ways back', (tester) async {
    final l10n = await open(tester, size: const Size(411, 891));
    for (final back in [find.byType(BackButton), find.text(l10n.haveAccount)]) {
      expect(find.byType(BackButton), findsNothing);
      await openSignUp(tester, l10n);
      expect(find.text(l10n.confirmPasswordLabel), findsOneWidget);
      await tester.ensureVisible(back);
      await tester.pumpAndSettle();
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text(l10n.forgotPassword), findsOneWidget);
    }
  });

  testWidgets('a wrong password: the message is on the screen', (tester) async {
    final l10n = await open(tester, textScale: 1.3);
    await logIn(
      tester,
      'resident@test.com',
      password: '${FakeAuthRepository.testPassword}x',
    );
    expectOnScreen(
      tester,
      find.text(l10n.authErrorInvalidCredentials),
      'message',
    );
  });
}
