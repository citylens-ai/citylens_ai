import 'dart:typed_data';

import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/features/close_task/ghost_camera_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// FR-45 / US-21: the ghost of the original photo over the camera preview.
// A colored box stands in for the camera (no camera in widget tests).

const _previewKey = Key('preview');
final _original = Uint8List.fromList([1, 2, 3]);

Future<void> pumpView(
  WidgetTester tester, {
  Uint8List? original,
  Locale locale = const Locale('he'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: GhostCameraView(
          preview: const SizedBox(
            key: _previewKey,
            width: 300,
            height: 400,
            child: ColoredBox(color: Colors.blue),
          ),
          original: original,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder get _ghost => find.byWidgetPredicate(
  (w) => w is Opacity && w.opacity == GhostCameraView.ghostOpacity,
);

void main() {
  testWidgets('the original shows at 35% over the preview, same size', (
    tester,
  ) async {
    await pumpView(tester, original: _original);

    expect(_ghost, findsOneWidget);
    final image = tester.widget<Image>(
      find.descendant(of: _ghost, matching: find.byType(Image)),
    );
    expect((image.image as MemoryImage).bytes, _original);
    // The ghost covers exactly the camera picture.
    expect(tester.getRect(_ghost), tester.getRect(find.byKey(_previewKey)));
    // It never takes taps meant for the camera.
    expect(
      find.ancestor(of: _ghost, matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
  });

  testWidgets('"Hide photo" hides the ghost, "Show photo" brings it back', (
    tester,
  ) async {
    await pumpView(tester, original: _original);

    await tester.tap(find.text('הסתר תמונה'));
    await tester.pumpAndSettle();
    expect(_ghost, findsNothing);
    expect(find.byKey(_previewKey), findsOneWidget);

    await tester.tap(find.text('הצג תמונה'));
    await tester.pumpAndSettle();
    expect(_ghost, findsOneWidget);
  });

  testWidgets('without an original: a normal camera with a short note', (
    tester,
  ) async {
    await pumpView(tester);

    expect(_ghost, findsNothing);
    expect(find.text('אין תמונה מקורית להשוואה'), findsOneWidget);
    expect(find.text('הסתר תמונה'), findsNothing);
  });

  testWidgets('Arabic and English texts', (tester) async {
    await pumpView(tester, original: _original, locale: const Locale('ar'));
    expect(find.text('إخفاء الصورة'), findsOneWidget);
    await pumpView(tester, locale: const Locale('en'));
    expect(find.text('No original photo to compare'), findsOneWidget);
  });
}
