// Documentation screenshots of S-1 (login, and with the language menu open)
// and S-11 (sign-up), in Hebrew.
//
// The other images in docs/screenshots/ were taken on an Android phone
// (1440 x 3120 pixels, 3.5 pixels per dp, light theme, Hebrew). These two are
// rendered by a widget test with the fake login backend, in the same size and
// with the same fonts as Android (Roboto + Noto Sans Hebrew and Arabic), plus a drawn
// status bar and gesture bar, so they look like the rest of the set.
//
// Skipped in a normal `flutter test`. To write the images again:
//   flutter test test/screenshots --dart-define=SCREENSHOTS=true

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';

import '../fake_auth_repository.dart';
import '../fake_issue_repository.dart';
import '../fakes/fake_photo_processor.dart';

const bool _enabled = bool.fromEnvironment('SCREENSHOTS');

/// Same pixels as the phone screenshots.
const Size _physicalSize = Size(1440, 3120);
const double _pixelRatio = 3.5;

/// System bars of the phone, in physical pixels.
const double _statusBarHeight = 143;
const double _gestureBarHeight = 84;

const String _outDir = 'docs/screenshots';

void main() {
  setUpAll(() async {
    if (!_enabled) return;
    await _loadFonts();
  });

  setUp(() => setAppLanguage('he'));

  testWidgets('S-1 login', (tester) async {
    await _startApp(tester);
    await _save(tester, '01_S-1_login.png');
  }, skip: !_enabled);

  testWidgets('S-1 language menu', (tester) async {
    await _startApp(tester);
    await tester.tap(find.byType(LanguageMenuButton));
    await _settle(tester);
    await _save(tester, '02_S-1_language_menu.png');
  }, skip: !_enabled);

  testWidgets('S-11 sign-up', (tester) async {
    await _startApp(tester);
    final l10n = lookupAppLocalizations(const Locale('he'));
    await tester.tap(find.text(l10n.createAccount));
    await _settle(tester);
    await _save(tester, '17_S-11_sign_up.png');
  }, skip: !_enabled);
}

final GlobalKey _screenKey = GlobalKey();

Future<void> _startApp(WidgetTester tester) async {
  tester.view.physicalSize = _physicalSize;
  tester.view.devicePixelRatio = _pixelRatio;
  const insets = FakeViewPadding(
    top: _statusBarHeight,
    bottom: _gestureBarHeight,
  );
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.reset);
  // Tests draw a hard black outline instead of shadows; the phone draws real
  // shadows (menu, logo). Switched back in [_save].
  debugDisableShadows = false;

  await tester.pumpWidget(
    RepaintBoundary(
      key: _screenKey,
      child: Directionality(
        // The system bars keep the phone's layout in every app language.
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            CityLensApp(
              authRepository: FakeAuthRepository(),
              issueRepository: FakeIssueRepository(),
              photoProcessor: FakePhotoProcessor(),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _statusBarHeight / _pixelRatio,
              child: _StatusBar(),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _gestureBarHeight / _pixelRatio,
              child: _GestureBar(),
            ),
          ],
        ),
      ),
    ),
  );
  await _settle(tester);
}

/// Lets real async work finish (the logo image is decoded outside the fake
/// clock), then settles animations.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _save(WidgetTester tester, String fileName) async {
  final boundary =
      _screenKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  File('$_outDir/$fileName').writeAsBytesSync(bytes!);
  // flutter_test checks that this debug flag is back to its default.
  debugDisableShadows = true;
}

/// Loads the fonts an Android phone uses, so text is not drawn as boxes.
///
/// Android draws Latin text with Roboto, and Hebrew and Arabic letters with
/// Noto Sans Hebrew and Noto Sans Arabic. flutter_tester does not fall back
/// from one font to another, so test/screenshots/fonts/merge_fonts.py merged
/// the three into one file per weight,
/// registered here as "Roboto" (the family of the app's text theme).
/// The Material icons come from the Flutter SDK.
Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final weight in ['Regular', 'Medium', 'Bold'])
      'test/screenshots/fonts/RobotoNoto-$weight.ttf',
  ]);

  // flutter_tester runs from <flutter>/bin/cache/artifacts/engine/<platform>/.
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  await load('MaterialIcons', [
    '${artifacts.path}/material_fonts/materialicons-regular.otf',
  ]);
}

/// Android status bar on a dark app header: clock and two notification icons
/// at the start, signal, Wi-Fi and battery at the end, all white.
class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    const color = Colors.white;
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 26),
      child: Row(
        children: [
          Text(
            '9:25',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 15,
              color: color,
              decoration: TextDecoration.none,
            ),
          ),
          SizedBox(width: 10),
          Icon(Icons.settings_outlined, size: 17, color: color),
          SizedBox(width: 6),
          Icon(Icons.shield_outlined, size: 17, color: color),
          Spacer(),
          Icon(Icons.signal_cellular_alt, size: 17, color: color),
          SizedBox(width: 4),
          Icon(Icons.wifi, size: 18, color: color),
          SizedBox(width: 6),
          _Battery(color: color),
        ],
      ),
    );
  }
}

class _Battery extends StatelessWidget {
  const _Battery({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 21,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.5),
          ),
        ),
        const SizedBox(width: 1),
        Container(
          width: 1.5,
          height: 4.5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(1),
          ),
        ),
      ],
    );
  }
}

/// Android gesture navigation handle at the bottom of a light screen.
class _GestureBar extends StatelessWidget {
  const _GestureBar();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 108,
        height: 4,
        decoration: BoxDecoration(
          color: const Color(0xFF5F5F5F),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
