// SF-10: light, dark or follow the phone (FR-66, US-33).

import 'package:citylens_ai/features/appearance/appearance_button.dart';
import 'package:citylens_ai/features/appearance/appearance_choices.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/after_photo_camera_screen.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart'
    show
        arabic,
        chooseLanguage,
        english,
        hebrew,
        startApp,
        tapText,
        visitAllScreens,
        logIn;

Brightness shownBrightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void setPhone(WidgetTester tester, Brightness brightness) {
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

String fieldText(WidgetTester tester, int index) => tester
    .widget<EditableText>(find.byType(EditableText).at(index))
    .controller
    .text;

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final androidCalls = <Object?>[];

  setUp(() {
    // The Android side: without an answer, setAppearance would wait forever.
    androidCalls.clear();
    messenger.setMockMethodCallHandler(appearanceChannel, (call) async {
      androidCalls.add((call.method, call.arguments));
      return null;
    });
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.system;
    appLocale.value = const Locale('he');
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    appLocale.value = const Locale('he');
  });

  group('saving and loading', () {
    for (final mode in ThemeMode.values) {
      testWidgets('${mode.name} is saved and loaded', (tester) async {
        await setAppearance(mode);
        // A new start of the app: only the device remembers.
        appAppearance.value = mode == ThemeMode.dark
            ? ThemeMode.light
            : ThemeMode.dark;
        await loadSavedAppearance();
        expect(appAppearance.value, mode);
      });
    }

    testWidgets('nothing saved: follow the phone', (tester) async {
      await loadSavedAppearance();
      expect(appAppearance.value, ThemeMode.system);
    });

    testWidgets('an unknown saved value: follow the phone', (tester) async {
      SharedPreferences.setMockInitialValues({appearanceKey: 'purple'});
      await loadSavedAppearance();
      expect(appAppearance.value, ThemeMode.system);
    });

    testWidgets('Android is told about the choice', (tester) async {
      await setAppearance(ThemeMode.dark);
      await setAppearance(ThemeMode.system);
      expect(androidCalls, [
        ('setNightMode', 'dark'),
        ('setNightMode', 'system'),
      ]);
    });
  });

  testWidgets('a saved dark choice is there in the first frame', (
    tester,
  ) async {
    setPhone(tester, Brightness.light);
    SharedPreferences.setMockInitialValues({appearanceKey: 'dark'});
    await loadSavedAppearance();
    await startApp(tester);
    expect(shownBrightness(tester), Brightness.dark);
  });

  testWidgets('follows the phone, also when it changes', (tester) async {
    setPhone(tester, Brightness.light);
    await startApp(tester);
    expect(shownBrightness(tester), Brightness.light);

    setPhone(tester, Brightness.dark);
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.dark);
  });

  testWidgets('a fixed choice does not follow the phone', (tester) async {
    await setAppearance(ThemeMode.light);
    setPhone(tester, Brightness.dark);
    await startApp(tester);
    expect(shownBrightness(tester), Brightness.light);
  });

  testWidgets('S-1: the button switches, and the typed text stays', (
    tester,
  ) async {
    setPhone(tester, Brightness.light);
    await startApp(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'half@');
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('מעבר למצב כהה'));
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.dark);
    expect(appAppearance.value, ThemeMode.dark);

    await tester.tap(find.byTooltip('מעבר למצב בהיר'));
    await tester.pumpAndSettle();
    expect(shownBrightness(tester), Brightness.light);

    expect(fieldText(tester, 0), 'half@');
    expect(fieldText(tester, 1), 'abc');
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('S-11: the phone changes while the form is half filled', (
    tester,
  ) async {
    setPhone(tester, Brightness.light);
    await startApp(tester);
    await tapText(tester, 'אין לך חשבון? הרשמה');
    final email = find.byType(EditableText).hitTestable().first;
    await tester.enterText(email, 'new@');

    setPhone(tester, Brightness.dark);
    await tester.pumpAndSettle();
    expect(find.text('new@'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('new@'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('side menu: three choices, and the menu stays open', (
    tester,
  ) async {
    setPhone(tester, Brightness.light);
    await startApp(tester);
    await logIn(tester, 'manager@test.com');
    await openMenu(tester);

    ThemeMode? selected() => tester
        .widget<RadioGroup<ThemeMode>>(find.byType(RadioGroup<ThemeMode>))
        .groupValue;
    expect(selected(), ThemeMode.system);

    await tapText(tester, 'כהה');
    expect(selected(), ThemeMode.dark);
    expect(shownBrightness(tester), Brightness.dark);

    await tapText(tester, 'בהיר');
    expect(shownBrightness(tester), Brightness.light);

    await tapText(tester, 'לפי הטלפון');
    expect(appAppearance.value, ThemeMode.system);
    expect(find.byType(AppearanceChoices), findsOneWidget);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final (language, texts) in [
      (null, hebrew),
      ('العربية', arabic),
      ('English', english),
    ]) {
      testWidgets('130% text, ${mode.name}, ${language ?? 'Hebrew'}: every '
          'screen and the side menu fit', (tester) async {
        appAppearance.value = mode;
        await startApp(tester, textScale: 1.3);
        if (language != null) await chooseLanguage(tester, language);
        expect(find.byType(AppearanceButton), findsOneWidget);
        // Any overflow fails the test. It ends with the side menu open.
        await visitAllScreens(tester, texts);
        expect(find.byType(AppearanceChoices), findsOneWidget);
        expect(shownBrightness(tester).name, mode.name);
      });
    }
  }

  testWidgets('the camera screen is black and dark in light mode too', (
    tester,
  ) async {
    // No camera in tests: the screen shows its error message.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        locale: const Locale('he'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const AfterPhotoCameraScreen(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.black,
    );
    expect(shownBrightness(tester), Brightness.dark);
  });
}
