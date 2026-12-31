// The layout of the resident screens S-6, S-7 and the location picker (SF-2):
// whole titles, large text, touch targets, small phones, the open keyboard,
// and what the resident can and cannot change.
//
// Drawn with the fonts of a phone, like crew_layout_test.dart.

import 'dart:async';
import 'dart:io';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_button.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/issue_location_map.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/coordinates_text.dart';
import 'package:citylens_ai/features/report/edit_report_view.dart';
import 'package:citylens_ai/features/report/location_picker_screen.dart';
import 'package:citylens_ai/features/report/photo_blur_badge.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:citylens_ai/features/report/report_pending_card.dart';
import 'package:citylens_ai/features/report/report_photo_area.dart';
import 'package:citylens_ai/features/report/severity_picker.dart';
import 'package:citylens_ai/features/report/status_chip.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/widgets/ai_badge.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:citylens_ai/widgets/plain_header.dart';
import 'package:citylens_ai/widgets/severity_label.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fakes/map_cache.dart';
import 'my_reports_test.dart' show addReport, issue;
import 'new_report_test.dart' show ReportRig, reveal, tapButton;
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _small = Size(360, 640);
const _smallest = Size(320, 568);
const _statusBar = 24.0;
const _navigationBar = 48.0;

Future<AppLocalizations> _open(
  WidgetTester tester,
  ReportRig rig, {
  Size size = _small,
  double textScale = 1,
  String language = 'he',
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  const bars = FakeViewPadding(top: _statusBar * 3, bottom: _navigationBar * 3);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(language);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: rig.reports.issues,
      photoProcessor: rig.processor,
      locationService: rig.location,
      classificationService: rig.classifier,
      reportRepository: rig.reports,
      takeReportPhoto: rig.takePhoto,
    ),
  );
  await tester.pumpAndSettle();
  final l10n = lookupAppLocalizations(Locale(language));
  await logIn(tester, 'resident@test.com', loginLabel: l10n.login);
  return l10n;
}

/// The text is drawn whole: inside the screen, on one line, without "…".
void _expectWhole(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(
    paragraph.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(paragraph.size.width + 0.5),
  );
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(tester.view.physicalSize.width / 3));
}

Finder _title(String title) =>
    find.descendant(of: find.byType(PlainHeader), matching: find.text(title));

/// Every text is at least 16 px, before the phone's text size. Only the
/// licence line of OpenStreetMap is smaller, as on every map.
void _expectTextSizes(WidgetTester tester) {
  for (final element in find.byType(RichText).evaluate()) {
    final text = (element.widget as RichText).text;
    final plain = text.toPlainText();
    if (plain.contains('OpenStreetMap')) continue;
    text.visitChildren((span) {
      // An icon is also a RichText, in the font of the icons.
      if (span.style?.fontFamily == 'MaterialIcons') return true;
      final size = span.style?.fontSize;
      if (size != null) expect(size, greaterThanOrEqualTo(16), reason: plain);
      return true;
    });
  }
}

Future<void> _expectGood(WidgetTester tester) async {
  _expectTextSizes(tester);
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(mockMapCache);
  late Directory dir;
  late ReportRig rig;

  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.light;
    dir = Directory.systemTemp.createTempSync('citylens_resident_layout');
    rig = ReportRig(dir);
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  for (final language in ['he', 'ar', 'en']) {
    for (final (size, scale) in [
      (_small, 1.0),
      (_small, 1.3),
      (_smallest, 1.3),
    ]) {
      final name =
          '$language ${size.width.toInt()}x${size.height.toInt()} '
          'x$scale';

      testWidgets('$name: S-6 from the photo to the end', (tester) async {
        // The longest texts: every message at once.
        rig.classifier.outcome = const ClassificationUnavailable(
          UnavailableReason.error,
        );
        rig.location.failure = LocationFailure.permissionDeniedForever;
        final l10n = await _open(
          tester,
          rig,
          size: size,
          textScale: scale,
          language: language,
        );
        _expectWhole(tester, _title(l10n.newReportTitle));
        expect(find.byType(AppearanceButton), findsOneWidget);
        // The camera button and its name are on the screen without scrolling.
        final send = tester.getRect(find.text(l10n.sendReport));
        expect(
          tester.getRect(find.text(l10n.takePhoto)).bottom,
          lessThan(send.top),
        );
        await _expectGood(tester);
        await reveal(tester, find.text(l10n.locationAfterPhoto));
        await _expectGood(tester);
        // Back to the top, where the camera button is.
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();

        await tapButton(tester, l10n.takePhoto);
        await _expectGood(tester);
        // The badge is whole and leaves "retake" free.
        final badge = tester.getRect(find.byType(PhotoBlurBadge));
        final photo = tester.getRect(find.byType(ReportPhotoArea));
        final retake = tester.getRect(
          find.ancestor(
            of: find.text(l10n.retakePhoto),
            matching: find.byWidgetPredicate((w) => w is OutlinedButton),
          ),
        );
        expect(photo.contains(badge.topLeft), isTrue);
        expect(photo.contains(badge.bottomRight), isTrue);
        expect(badge.overlaps(retake), isFalse);
        // Five buttons on one line, at least 48 wide, with whole texts.
        await reveal(tester, find.byType(SeverityPicker));
        await _expectGood(tester);
        final levels = [
          for (var level = 1; level <= 5; level++)
            tester.getRect(
              find.ancestor(
                of: find.text('$level'),
                matching: find.byType(InkWell),
              ),
            ),
        ];
        for (final rect in levels) {
          expect(rect.width, greaterThanOrEqualTo(48));
          expect(rect.height, greaterThanOrEqualTo(48));
          expect(rect.top, levels.first.top);
        }
        for (final text in [l10n.severityLowest, l10n.severityHighest]) {
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(text))
                .didExceedMaxLines,
            isFalse,
          );
        }
        await reveal(tester, find.byType(TextField));
        await _expectGood(tester);
        await reveal(tester, find.text(l10n.tryAgain));
        await _expectGood(tester);
      });

      testWidgets('$name: S-7', (tester) async {
        for (final status in IssueStatus.values) {
          addReport(
            rig,
            status.name,
            type: IssueType.brokenSidewalk, // the longest name
            status: status,
            description: 'TEST ' * 20,
          );
        }
        addReport(rig, 'waiting', waitingToSend: true);
        final l10n = await _open(
          tester,
          rig,
          size: size,
          textScale: scale,
          language: language,
        );
        await tester.tap(find.text(l10n.myReportsTitle));
        await tester.pumpAndSettle();
        _expectWhole(tester, _title(l10n.myReportsTitle));
        expect(find.byType(AppearanceButton), findsOneWidget);
        await _expectGood(tester);
        await reveal(tester, find.text(l10n.waitingToSend));
        await _expectGood(tester);
      });

      testWidgets('$name: the picker, nothing covers the pin', (tester) async {
        rig.location.failure = LocationFailure.permissionDenied;
        final l10n = await _open(
          tester,
          rig,
          size: size,
          textScale: scale,
          language: language,
        );
        await tapButton(tester, l10n.takePhoto);
        await tapButton(tester, l10n.chooseOnMap);
        await _expectGood(tester); // also: the map has a spoken label
        expect(
          find.bySemanticsLabel(l10n.pickLocationMapLabel),
          findsOneWidget,
        );
        _expectWhole(tester, find.text(l10n.pickLocationTitle));

        final pin = tester.getRect(find.byIcon(Icons.location_on));
        final map = tester.getRect(find.byType(FlutterMap));
        expect(map.size, size, reason: 'full screen');
        // The tip of the pin is the middle of the map.
        expect(pin.bottomCenter, offsetMoreOrLessEquals(map.center));
        for (final other in [
          find.byIcon(Icons.add),
          find.byIcon(Icons.remove),
          find.text(l10n.pickLocationHint),
          find.text('© OpenStreetMap contributors'),
          find.byType(CoordinatesText),
        ]) {
          expect(
            tester.getRect(other).overlaps(pin),
            isFalse,
            reason: '$other',
          );
        }
        // The buttons are between the instruction and the credit.
        expect(
          tester.getRect(find.byTooltip(l10n.zoomIn)).top,
          greaterThan(tester.getRect(find.text(l10n.pickLocationHint)).bottom),
        );
        expect(
          tester.getRect(find.byTooltip(l10n.zoomOut)).bottom,
          lessThanOrEqualTo(
            tester.getRect(find.text('© OpenStreetMap contributors')).top,
          ),
        );
      });
    }
  }

  // A phone on its side. The navigation bar is at the bottom (gestures) or at
  // one side (three buttons), and the camera cutout at the other side.
  for (final language in ['he', 'ar', 'en']) {
    for (final scale in [1.0, 1.3]) {
      for (final (size, name, bars) in [
        (
          const Size(640, 360),
          'gestures',
          const FakeViewPadding(top: 24 * 3, bottom: 24 * 3),
        ),
        (
          const Size(640, 360),
          'three buttons',
          const FakeViewPadding(top: 24 * 3, right: 48 * 3, left: 32 * 3),
        ),
        (
          const Size(568, 320),
          'three buttons, low',
          const FakeViewPadding(top: 24 * 3, left: 48 * 3),
        ),
      ]) {
        testWidgets('$language x$scale: the picker on a phone on its side, '
            '$name', (tester) async {
          rig.location.failure = LocationFailure.permissionDenied;
          final l10n = await _open(
            tester,
            rig,
            size: const Size(411, 891),
            textScale: scale,
            language: language,
          );
          await tapButton(tester, l10n.takePhoto);
          await tapButton(tester, l10n.chooseOnMap);
          // The phone is turned while the picker is open.
          tester.view.physicalSize = size * 3;
          tester.view.padding = bars;
          tester.view.viewPadding = bars;
          await tester.pumpAndSettle();
          await _expectGood(tester);

          final screen = Offset.zero & size;
          final pin = tester.getRect(find.byIcon(Icons.location_on));
          expect(pin.bottomCenter, offsetMoreOrLessEquals(screen.center));
          final parts = [
            find.byType(BackButton),
            find.text(l10n.pickLocationTitle),
            find.text(l10n.pickLocationHint),
            find.byTooltip(l10n.zoomIn),
            find.byTooltip(l10n.zoomOut),
            find.text('© OpenStreetMap contributors'),
            find.byType(CoordinatesText),
            find.byType(PrimaryButton),
          ].map(tester.getRect).toList();
          for (final (i, part) in parts.indexed) {
            expect(part.overlaps(pin), isFalse, reason: 'part $i, pin');
            expect(part.top, greaterThanOrEqualTo(24), reason: 'part $i');
            expect(
              part.bottom,
              lessThanOrEqualTo(size.height - bars.bottom / 3),
            );
            expect(part.left, greaterThanOrEqualTo(bars.left / 3));
            expect(part.right, lessThanOrEqualTo(size.width - bars.right / 3));
            for (final other in parts.skip(i + 1)) {
              expect(part.overlaps(other), isFalse, reason: 'part $i');
            }
          }

          // The point under the pin is still the one that is returned.
          final point = tester
              .widget<CoordinatesText>(find.byType(CoordinatesText))
              .point;
          await tester.tap(find.byType(PrimaryButton));
          await tester.pumpAndSettle();
          await reveal(tester, find.text(l10n.locationFromMap));
          expect(
            tester.widget<CoordinatesText>(find.byType(CoordinatesText)).point,
            point,
          );
        });
      }
    }
  }

  testWidgets('the zoom buttons keep the point; the coordinates follow the '
      'map', (tester) async {
    final l10n = await _open(tester, rig, size: const Size(411, 891));
    await tapButton(tester, l10n.takePhoto);
    await tapButton(tester, l10n.changeLocation);
    LatLng shown() =>
        tester.widget<CoordinatesText>(find.byType(CoordinatesText)).point;
    double zoom() => MapCamera.of(tester.element(find.byType(TileLayer))).zoom;
    final start = shown();
    expect(zoom(), 18);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip(l10n.zoomIn));
      await tester.pumpAndSettle();
    }
    expect(zoom(), 19, reason: 'the last zoom that has tiles');
    await tester.tap(find.byTooltip(l10n.zoomOut));
    await tester.pumpAndSettle();
    expect(zoom(), 18);
    expect(shown().latitude, closeTo(start.latitude, 1e-9));

    await tester.dragFrom(const Offset(200, 350), const Offset(0, -80));
    await tester.pumpAndSettle();
    final moved = shown();
    expect(moved.latitude, lessThan(start.latitude));
    await tester.tap(find.text(l10n.confirmLocation));
    await tester.pumpAndSettle();
    expect(find.byType(LocationPickerScreen), findsNothing);

    // S-6 shows the new point, as numbers and on the small map.
    await reveal(tester, find.text(l10n.locationFromMap));
    expect(shown(), moved);
    final map = tester.widget<IssueLocationMap>(find.byType(IssueLocationMap));
    expect((map.lat, map.lng), (moved.latitude, moved.longitude));
  });

  testWidgets('the back button of the picker keeps the old point', (
    tester,
  ) async {
    final l10n = await _open(tester, rig);
    await tapButton(tester, l10n.takePhoto);
    await tapButton(tester, l10n.changeLocation);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(await reveal(tester, find.text(l10n.locationDetected)), findsOne);
  });

  testWidgets('an AI severity is only shown, the resident cannot change it', (
    tester,
  ) async {
    final l10n = await _open(tester, rig, size: const Size(411, 1600));
    await tapButton(tester, l10n.takePhoto);
    expect(find.byType(AiBadge), findsOneWidget);
    final severity = find.byType(SeverityLabel);
    expect(tester.widget<SeverityLabel>(severity).severity, 4);
    await tester.tap(severity, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.widget<SeverityLabel>(severity).severity, 4);
    for (final control in [InkWell, Slider, GestureDetector]) {
      expect(
        find.descendant(of: severity, matching: find.byType(control)),
        findsNothing,
      );
    }
    // Choosing another type does not change it either.
    await tester.tap(find.text(IssueType.pothole.label(l10n)));
    await tester.pumpAndSettle();
    expect(tester.widget<SeverityLabel>(severity).severity, 4);
  });

  testWidgets('the open keyboard does not cover the description', (
    tester,
  ) async {
    final l10n = await _open(tester, rig, size: _smallest, textScale: 1.3);
    await tapButton(tester, l10n.takePhoto);
    final field = await reveal(tester, find.byType(TextField));
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260 * 3);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'TEST');
    await tester.pumpAndSettle();
    final text = tester.getRect(find.byType(EditableText));
    expect(text.top, greaterThan(_statusBar));
    expect(text.bottom, lessThanOrEqualTo(568 - 260));
    expect(tester.takeException(), isNull);
  });

  testWidgets('before the photo: a tall photo area and two cards without '
      'controls, and no location is asked for', (tester) async {
    final l10n = await _open(tester, rig, size: const Size(411, 891));
    final area = tester.getSize(find.byType(ReportPhotoArea)).height;
    expect(area / 891, inInclusiveRange(0.32, 0.38));
    final cards = find.byType(ReportPendingCard);
    expect(cards, findsNWidgets(2));
    expect(find.text(l10n.detailsAfterPhoto), findsOneWidget);
    expect(find.text(l10n.locationAfterPhoto), findsOneWidget);
    for (final control in [InkWell, ChoiceChip, TextField]) {
      expect(
        find.descendant(of: cards, matching: find.byType(control)),
        findsNothing,
      );
    }
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(PhotoBlurBadge), findsNothing);
    expect(rig.location.calls, 0);

    await tapButton(tester, l10n.takePhoto);
    expect(cards, findsNothing);
    expect(find.byType(PhotoBlurBadge), findsOneWidget);
    expect(rig.location.calls, 1);
  });

  testWidgets('on a small phone the details card is visible before the photo', (
    tester,
  ) async {
    final l10n = await _open(tester, rig);
    expect(
      tester.getRect(find.text(l10n.detailsAfterPhoto)).bottom,
      lessThan(tester.getRect(find.text(l10n.sendReport)).top),
    );
  });

  testWidgets('no blur, no badge', (tester) async {
    rig.processor.failNext = PhotoProcessingFailure.textDetectionFailed;
    final l10n = await _open(tester, rig);
    await tapButton(tester, l10n.takePhoto);
    expect(find.text(l10n.photoProcessingFailed), findsOneWidget);
    expect(find.byType(PhotoBlurBadge), findsNothing);
    expect(find.byType(ReportPendingCard), findsWidgets);
  });

  for (final language in ['he', 'ar', 'en']) {
    testWidgets('$language: the edit screen, whole title and light / dark', (
      tester,
    ) async {
      final l10n = await _open(
        tester,
        rig,
        size: _smallest,
        textScale: 1.3,
        language: language,
      );
      rig.reports.issues
        ..put(issue('i', type: IssueType.waste))
        ..setPhoto('i', 'p');
      unawaited(
        Navigator.push(
          tester.element(find.byType(ReportPhotoArea)),
          MaterialPageRoute<void>(
            builder: (_) => EditReportView(
              original: Report(
                id: 'r',
                userId: 'u',
                issueId: 'i',
                photoId: 'p',
                type: IssueType.waste,
                description: 'TEST',
                createdAt: DateTime(2026, 12, 13),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectWhole(tester, _title(l10n.editReportTitle));
      await _expectGood(tester);
      await tester.tap(find.byType(AppearanceButton));
      await tester.pumpAndSettle();
      expect(appAppearance.value, ThemeMode.dark);
      // What is typed stays.
      expect(find.text('TEST'), findsOneWidget);

      // "Other" needs a description here too.
      await tester.tap(find.byType(DropdownButtonFormField<IssueType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(IssueType.other.label(l10n)).last);
      await tester.pumpAndSettle();
      bool canSave() =>
          tester.widget<FilledButton>(find.byType(FilledButton)).enabled;
      expect(canSave(), isTrue);
      expect(find.text(l10n.descriptionRequired), findsNothing);
      await tester.enterText(find.byType(TextField), '  ');
      await tester.pumpAndSettle();
      expect(canSave(), isFalse);
      expect(find.text(l10n.descriptionRequired), findsOneWidget);
      await _expectGood(tester);

      // SF-19: the crew starts to work on it.
      rig.reports.issues.put(
        issue('i', type: IssueType.waste, status: IssueStatus.planned),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportLockedTooltip), findsOneWidget);
      await _expectGood(tester);
    });
  }

  testWidgets('one main button at a time', (tester) async {
    rig.reports.holdWrites = Completer<void>();
    final l10n = await _open(tester, rig, size: const Size(411, 1600));
    expect(find.byType(FilledButton), findsOneWidget); // Send, not ready yet
    await tapButton(tester, l10n.takePhoto);
    expect(find.byType(FilledButton), findsOneWidget);
    await tester.tap(find.text(l10n.sendReport));
    await tester.pump();
    expect(find.text(l10n.sending), findsOneWidget);
    rig.reports.holdWrites!.complete();
    await tester.pumpAndSettle();
    // Sent: "New report" is the main button now.
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.text(l10n.sendReport), findsNothing);
  });

  testWidgets('S-7: a report that waits has no status chip', (tester) async {
    addReport(rig, 'waiting', waitingToSend: true);
    final l10n = await _open(tester, rig);
    await tester.tap(find.text(l10n.myReportsTitle));
    await tester.pumpAndSettle();
    expect(find.text(l10n.waitingToSend), findsOneWidget);
    expect(find.byType(StatusChip), findsNothing);
  });
}
