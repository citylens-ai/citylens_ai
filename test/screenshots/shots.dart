import 'dart:io';
import 'dart:ui' as ui;

import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/map_cache.dart';
import 'phone_fonts.dart';

/// Where the pictures are written. Empty in a normal `flutter test`.
const String shotsFolder = String.fromEnvironment('SHOTS');

typedef ShotSettings = ({
  String name,
  String language,
  Size size,
  double textScale,
  ThemeMode mode,
});

/// The three languages on a normal phone, then the hard cases.
const List<ShotSettings> shotSettings = [
  (
    name: 'he',
    language: 'he',
    size: Size(412, 892),
    textScale: 1,
    mode: ThemeMode.light,
  ),
  (
    name: 'ar_dark',
    language: 'ar',
    size: Size(412, 892),
    textScale: 1,
    mode: ThemeMode.dark,
  ),
  (
    name: 'en',
    language: 'en',
    size: Size(412, 892),
    textScale: 1,
    mode: ThemeMode.light,
  ),
  (
    name: 'ar_small_130',
    language: 'ar',
    size: Size(360, 640),
    textScale: 1.3,
    mode: ThemeMode.light,
  ),
  (
    name: 'he_landscape_dark',
    language: 'he',
    size: Size(640, 360),
    textScale: 1,
    mode: ThemeMode.dark,
  ),
];

final GlobalKey _screen = GlobalKey();

void prepareShots() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
  });
}

Future<void> startShot(
  WidgetTester tester,
  ShotSettings shot,
  Widget app,
) async {
  tester.view.devicePixelRatio = 2;
  tester.view.physicalSize = shot.size * 2;
  const bars = FakeViewPadding(top: 24 * 2, bottom: 24 * 2);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  tester.platformDispatcher.textScaleFactorTestValue = shot.textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(shot.language);
  appAppearance.value = shot.mode;
  debugDisableShadows = false;
  await tester.pumpWidget(RepaintBoundary(key: _screen, child: app));
  await tester.pumpAndSettle();
}

Future<void> saveShot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary =
      _screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$shotsFolder/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// flutter_test checks that this flag is back before the test ends.
void endShots() => debugDisableShadows = true;
